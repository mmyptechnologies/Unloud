import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../firebase_options.dart';

/// User-facing auth error mapped from Firebase error codes.
class AuthFailure implements Exception {
  const AuthFailure(this.code, this.message);

  factory AuthFailure.fromFirebase(FirebaseAuthException e) => AuthFailure(
        e.code,
        switch (e.code) {
          'invalid-email' => 'Enter a valid email address.',
          'user-disabled' => 'This account has been disabled.',
          'user-not-found' ||
          'wrong-password' ||
          'invalid-credential' =>
            'Incorrect email or password.',
          'email-already-in-use' =>
            'An account already exists with this email.',
          'weak-password' => 'Choose a password with at least 6 characters.',
          'operation-not-allowed' =>
            'This sign-in method is not enabled yet.',
          'too-many-requests' => 'Too many attempts. Try again shortly.',
          'network-request-failed' =>
            'No internet connection. Check your network and retry.',
          'credential-already-in-use' =>
            'This account is already linked to another Unloud profile.',
          'requires-recent-login' =>
            'Please sign in again before deleting your account.',
          _ => e.message ?? 'Authentication failed. Please try again.',
        },
      );

  final String code;
  final String message;

  @override
  String toString() => message;
}

/// Immutable representation of the current Firebase user.
@immutable
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.isAnonymous,
    this.email,
    this.displayName,
    this.emailVerified = false,
    this.providerIds = const [],
  });

  factory AuthUser.fromFirebase(User user) => AuthUser(
        uid: user.uid,
        isAnonymous: user.isAnonymous,
        email: user.email,
        displayName: user.displayName,
        emailVerified: user.emailVerified,
        providerIds: user.providerData.map((p) => p.providerId).toList(),
      );

  final String uid;
  final bool isAnonymous;
  final String? email;
  final String? displayName;
  final bool emailVerified;
  final List<String> providerIds;

  bool get hasEmailPassword => providerIds.contains('password');
  bool get hasGoogle => providerIds.contains('google.com');
  bool get hasApple => providerIds.contains('apple.com');

  String get label => email ?? displayName ?? (isAnonymous ? 'Guest' : 'Signed in');

  String get providersSummary {
    final labels = <String>[
      if (hasEmailPassword) 'Email',
      if (hasGoogle) 'Google',
      if (hasApple) 'Apple',
    ];
    if (labels.isEmpty) return isAnonymous ? 'Guest session' : 'Connected';
    return labels.join(' · ');
  }
}

/// Abstract auth backend so widget tests never touch Firebase native channels.
abstract class AuthBackend {
  AuthUser? get currentUser;
  Stream<AuthUser?> get authStateChanges;
  Future<AuthUser?> ensureSignedIn();
  Future<AuthUser?> signInWithEmail(String email, String password);
  Future<AuthUser?> registerWithEmail(
    String email,
    String password, {
    String? displayName,
  });
  Future<void> sendPasswordReset(String email);
  Future<void> sendEmailVerification();
  Future<AuthUser?> reloadUser();
  Future<AuthUser?> linkOrSignInWithGoogle();
  Future<AuthUser?> linkOrSignInWithApple();
  Future<void> signOut();
  Future<void> deleteAccount();
}

/// No-op auth backend used in tests and previews when Firebase is not running.
class StubAuthBackend implements AuthBackend {
  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> get authStateChanges => Stream.value(null);

  @override
  Future<AuthUser?> ensureSignedIn() async => null;

  @override
  Future<AuthUser?> signInWithEmail(String email, String password) async => null;

  @override
  Future<AuthUser?> registerWithEmail(
    String email,
    String password, {
    String? displayName,
  }) async =>
      null;

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<AuthUser?> reloadUser() async => null;

  @override
  Future<AuthUser?> linkOrSignInWithGoogle() async => null;

  @override
  Future<AuthUser?> linkOrSignInWithApple() async => null;

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount() async {}
}

class FirebaseAuthBackend implements AuthBackend {
  FirebaseAuthBackend({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _functions =
            functions ?? FirebaseFunctions.instanceFor(region: 'asia-south1');

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  bool _googleInitialized = false;

  @override
  AuthUser? get currentUser {
    final u = _auth.currentUser;
    return u == null ? null : AuthUser.fromFirebase(u);
  }

  @override
  Stream<AuthUser?> get authStateChanges => _auth
      .authStateChanges()
      .map((u) => u == null ? null : AuthUser.fromFirebase(u));

  @override
  Future<AuthUser?> ensureSignedIn() async {
    var user = _auth.currentUser;
    if (user == null) {
      final cred = await _auth.signInAnonymously();
      user = cred.user;
    }
    if (user != null) {
      await _ensureUserDoc(user);
      return AuthUser.fromFirebase(user);
    }
    return null;
  }

  Future<void> _ensureUserDoc(User user) async {
    try {
      final ref = _firestore.collection('users').doc(user.uid);
      final snap = await ref.get();
      final data = <String, Object?>{
        'platform': defaultTargetPlatform.name,
        'lastSeenAt': FieldValue.serverTimestamp(),
        if (user.email != null) 'email': user.email,
        if (user.displayName != null && user.displayName!.isNotEmpty)
          'displayName': user.displayName,
      };
      if (!snap.exists) {
        data['createdAt'] = FieldValue.serverTimestamp();
      }
      await ref.set(data, SetOptions(merge: true));
    } on Object catch (e) {
      if (kDebugMode) debugPrint('ensureUserDoc failed: $e');
    }
  }

  @override
  Future<AuthUser?> signInWithEmail(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final u = cred.user;
      if (u != null) {
        await _ensureUserDoc(u);
        return AuthUser.fromFirebase(u);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebase(e);
    }
  }

  @override
  Future<AuthUser?> registerWithEmail(
    String email,
    String password, {
    String? displayName,
  }) async {
    final trimmedEmail = email.trim();
    final trimmedName = displayName?.trim();
    try {
      User? u;
      final current = _auth.currentUser;
      if (current != null && current.isAnonymous) {
        final cred = EmailAuthProvider.credential(
          email: trimmedEmail,
          password: password,
        );
        try {
          u = (await current.linkWithCredential(cred)).user;
        } on FirebaseAuthException catch (e) {
          if (e.code == 'credential-already-in-use' ||
              e.code == 'email-already-in-use') {
            rethrow;
          }
          u = (await _auth.createUserWithEmailAndPassword(
            email: trimmedEmail,
            password: password,
          ))
              .user;
        }
      } else {
        u = (await _auth.createUserWithEmailAndPassword(
          email: trimmedEmail,
          password: password,
        ))
            .user;
      }
      if (u != null) {
        if (trimmedName != null && trimmedName.isNotEmpty) {
          await u.updateDisplayName(trimmedName);
        }
        if (!u.emailVerified) {
          unawaited(u.sendEmailVerification().catchError((Object _) {}));
        }
        await u.reload();
        final fresh = _auth.currentUser ?? u;
        await _ensureUserDoc(fresh);
        return AuthUser.fromFirebase(fresh);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebase(e);
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebase(e);
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    try {
      final user = _auth.currentUser;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
      }
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebase(e);
    }
  }

  @override
  Future<AuthUser?> reloadUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    await user.reload();
    final fresh = _auth.currentUser;
    return fresh == null ? null : AuthUser.fromFirebase(fresh);
  }

  Future<void> _initGoogleSignIn() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: defaultTargetPlatform == TargetPlatform.android
          ? DefaultFirebaseOptions.googleServerClientId
          : null,
    );
    _googleInitialized = true;
  }

  @override
  Future<AuthUser?> linkOrSignInWithGoogle() async {
    try {
      await _initGoogleSignIn();
      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      if (idToken == null) return currentUser;
      final cred = GoogleAuthProvider.credential(idToken: idToken);
      return await _linkOrSignInCredential(cred);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebase(e);
    }
  }

  @override
  Future<AuthUser?> linkOrSignInWithApple() async {
    try {
      final provider = AppleAuthProvider()
        ..addScope('email')
        ..addScope('name');
      final current = _auth.currentUser;
      if (current != null && current.isAnonymous) {
        try {
          final linked = await current.linkWithProvider(provider);
          final u = linked.user;
          if (u != null) {
            await _ensureUserDoc(u);
            return AuthUser.fromFirebase(u);
          }
        } on FirebaseAuthException catch (e) {
          if (e.code != 'credential-already-in-use' &&
              e.code != 'provider-already-linked') {
            rethrow;
          }
        }
      }
      final signed = await _auth.signInWithProvider(provider);
      final u = signed.user;
      if (u != null) {
        await _ensureUserDoc(u);
        return AuthUser.fromFirebase(u);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebase(e);
    }
  }

  Future<AuthUser?> _linkOrSignInCredential(AuthCredential cred) async {
    final current = _auth.currentUser;
    if (current != null && current.isAnonymous) {
      try {
        final linked = await current.linkWithCredential(cred);
        final u = linked.user;
        if (u != null) {
          await _ensureUserDoc(u);
          return AuthUser.fromFirebase(u);
        }
      } on FirebaseAuthException catch (e) {
        if (e.code != 'credential-already-in-use' &&
            e.code != 'provider-already-linked') {
          rethrow;
        }
      }
    }
    final signed = await _auth.signInWithCredential(cred);
    final u = signed.user;
    if (u != null) {
      await _ensureUserDoc(u);
      return AuthUser.fromFirebase(u);
    }
    return null;
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    await ensureSignedIn();
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _functions.httpsCallable('deleteAccount').call<void>();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebase(e);
    } on Object {
      try {
        await _auth.currentUser?.delete();
      } on FirebaseAuthException catch (e) {
        throw AuthFailure.fromFirebase(e);
      }
    }
    await _auth.signOut();
  }
}

final authBackendProvider = Provider<AuthBackend>((_) {
  if (Firebase.apps.isEmpty) return StubAuthBackend();
  return FirebaseAuthBackend();
});

final authUserProvider = StreamProvider<AuthUser?>((ref) {
  final backend = ref.watch(authBackendProvider);
  return backend.authStateChanges;
});
