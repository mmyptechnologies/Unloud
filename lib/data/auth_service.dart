import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../firebase_options.dart';

/// Immutable representation of the current Firebase user.
@immutable
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.isAnonymous,
    this.email,
    this.displayName,
    this.providerIds = const [],
  });

  factory AuthUser.fromFirebase(User user) => AuthUser(
        uid: user.uid,
        isAnonymous: user.isAnonymous,
        email: user.email,
        displayName: user.displayName,
        providerIds: user.providerData.map((p) => p.providerId).toList(),
      );

  final String uid;
  final bool isAnonymous;
  final String? email;
  final String? displayName;
  final List<String> providerIds;

  String get label => email ?? displayName ?? 'Signed in';
}

/// Abstract auth backend so widget tests never touch Firebase native channels.
abstract class AuthBackend {
  AuthUser? get currentUser;
  Stream<AuthUser?> get authStateChanges;
  Future<AuthUser?> ensureSignedIn();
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
      await _ensureUserDoc(user.uid);
      return AuthUser.fromFirebase(user);
    }
    return null;
  }

  Future<void> _ensureUserDoc(String uid) async {
    try {
      final ref = _firestore.collection('users').doc(uid);
      final snap = await ref.get();
      if (!snap.exists) {
        await ref.set({
          'createdAt': FieldValue.serverTimestamp(),
          'platform': defaultTargetPlatform.name,
        }, SetOptions(merge: true));
      }
    } on Object catch (e) {
      if (kDebugMode) debugPrint('ensureUserDoc failed: $e');
    }
  }

  Future<void> _initGoogleSignIn() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId:
          defaultTargetPlatform == TargetPlatform.android
              ? DefaultFirebaseOptions.googleServerClientId
              : null,
    );
    _googleInitialized = true;
  }

  @override
  Future<AuthUser?> linkOrSignInWithGoogle() async {
    await _initGoogleSignIn();
    final googleUser = await GoogleSignIn.instance.authenticate();
    final idToken = googleUser.authentication.idToken;
    if (idToken == null) return currentUser;
    final cred = GoogleAuthProvider.credential(idToken: idToken);
    return _linkOrSignInCredential(cred);
  }

  @override
  Future<AuthUser?> linkOrSignInWithApple() async {
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    final current = _auth.currentUser;
    if (current != null && current.isAnonymous) {
      try {
        final linked = await current.linkWithProvider(provider);
        final u = linked.user;
        if (u != null) {
          await _ensureUserDoc(u.uid);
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
      await _ensureUserDoc(u.uid);
      return AuthUser.fromFirebase(u);
    }
    return null;
  }

  Future<AuthUser?> _linkOrSignInCredential(AuthCredential cred) async {
    final current = _auth.currentUser;
    if (current != null && current.isAnonymous) {
      try {
        final linked = await current.linkWithCredential(cred);
        final u = linked.user;
        if (u != null) {
          await _ensureUserDoc(u.uid);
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
      await _ensureUserDoc(u.uid);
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
    } on Object {
      await _auth.currentUser?.delete();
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
