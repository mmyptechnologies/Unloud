import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unloud/core/theme/unloud_theme.dart';
import 'package:unloud/data/auth_service.dart';
import 'package:unloud/data/billing_service.dart';
import 'package:unloud/data/device.dart';
import 'package:unloud/data/entitlement_service.dart';
import 'package:unloud/features/account/account_screen.dart';
import 'package:unloud/features/account/auth_screen.dart';
import 'package:unloud/l10n/app_localizations.dart';

class _FakeAuthBackend extends StubAuthBackend {
  _FakeAuthBackend({this.user});
  final AuthUser? user;
  String? lastEmail;
  String? lastResetEmail;
  bool googleCalled = false;
  bool appleCalled = false;

  @override
  AuthUser? get currentUser => user;

  @override
  Stream<AuthUser?> get authStateChanges => Stream.value(user);

  @override
  Future<AuthUser?> signInWithEmail(String email, String password) async {
    lastEmail = email.trim();
    return AuthUser(
      uid: 'u1',
      isAnonymous: false,
      email: email.trim(),
      emailVerified: true,
      providerIds: const ['password'],
    );
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    lastResetEmail = email.trim();
  }

  @override
  Future<AuthUser?> linkOrSignInWithGoogle() async {
    googleCalled = true;
    return const AuthUser(
      uid: 'g1',
      isAnonymous: false,
      email: 'g@unloud.app',
      providerIds: ['google.com'],
    );
  }

  @override
  Future<AuthUser?> linkOrSignInWithApple() async {
    appleCalled = true;
    return const AuthUser(
      uid: 'a1',
      isAnonymous: false,
      email: 'a@unloud.app',
      providerIds: ['apple.com'],
    );
  }
}

Widget _wrap(
  Widget child, {
  TargetPlatform platform = TargetPlatform.android,
  AuthBackend? auth,
  AuthUser? user,
  EntitlementState? entitlement,
}) =>
    ProviderScope(
      overrides: [
        platformProvider.overrideWithValue(platform),
        authBackendProvider.overrideWithValue(auth ?? _FakeAuthBackend(user: user)),
        authUserProvider.overrideWith((_) => Stream.value(user)),
        if (entitlement != null)
          entitlementProvider.overrideWith((_) => Stream.value(entitlement)),
      ],
      child: MaterialApp(
        theme: unloudLightTheme(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );

void main() {
  test('Apple verification sends an app receipt for either StoreKit format', () async {
    expect(await appleReceiptForVerification('base64==', () async => null), 'base64==');
    expect(await appleReceiptForVerification('a.b.c', () async => 'fresh=='), 'fresh==');
    await expectLater(
      appleReceiptForVerification('a.b.c', () async => null),
      throwsStateError,
    );
  });
  group('AuthUser & AuthFailure', () {
    test('formats providers summary and labels', () {
      const guest = AuthUser(uid: 'anon', isAnonymous: true);
      expect(guest.label, 'Guest');
      expect(guest.providersSummary, 'Guest session');

      const member = AuthUser(
        uid: 'u1',
        isAnonymous: false,
        email: 'hi@unloud.app',
        providerIds: ['password', 'google.com', 'apple.com'],
      );
      expect(member.hasEmailPassword, true);
      expect(member.hasGoogle, true);
      expect(member.hasApple, true);
      expect(member.providersSummary, 'Email · Google · Apple');
    });

    test('maps FirebaseAuthException codes to clear messages', () {
      expect(
        AuthFailure.fromFirebase(
          FirebaseAuthException(code: 'invalid-credential'),
        ).message,
        'Incorrect email or password.',
      );
      expect(
        AuthFailure.fromFirebase(
          FirebaseAuthException(code: 'email-already-in-use'),
        ).message,
        'An account already exists with this email.',
      );
    });
  });

  group('EntitlementState.fromUserDoc', () {
    final now = DateTime(2026, 12, 22);

    test('handles null, bool legacy, active, expired, trial, grace', () {
      expect(EntitlementState.fromUserDoc(null).pro, false);
      expect(EntitlementState.fromUserDoc({'pro': true}).pro, true);

      final active = EntitlementState.fromUserDoc(
        {
          'trialUsed': true,
          'pro': {
            'active': true,
            'source': 'apple',
            'plan': 'yearly',
            'status': 'trial',
            'currentPeriodEnd': Timestamp.fromDate(
              now.add(const Duration(days: 3)),
            ),
          },
        },
        now: now,
      );
      expect(active.pro, true);
      expect(active.isTrialEligible, false);
      expect(active.statusLabel, 'Free trial');
      expect(active.source, 'apple');

      final expired = EntitlementState.fromUserDoc(
        {
          'pro': {
            'active': true,
            'status': 'active',
            'currentPeriodEnd': Timestamp.fromDate(
              now.subtract(const Duration(days: 1)),
            ),
          },
        },
        now: now,
      );
      expect(expired.pro, false);
    });
  });

  group('AuthScreen & AccountScreen', () {
    testWidgets('AuthScreen shows Google on Android and Apple on iOS', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const AuthScreen(), platform: TargetPlatform.android),
      );
      await tester.pumpAndSettle();
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue with Apple'), findsNothing);

      await tester.pumpWidget(
        _wrap(const AuthScreen(), platform: TargetPlatform.iOS),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Continue with Apple'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Continue with Apple'), findsOneWidget);
    });

    testWidgets('AccountScreen shows Pro membership details', (tester) async {
      const user = AuthUser(
        uid: 'u1',
        isAnonymous: false,
        email: 'member@unloud.app',
        displayName: 'Unloud Member',
        emailVerified: true,
        providerIds: ['password'],
      );
      final ent = EntitlementState(
        pro: true,
        trialUsed: true,
        plan: 'yearly',
        status: 'active',
        source: 'apple',
        expiresAt: DateTime(2027, 12, 22),
      );
      await tester.pumpWidget(
        _wrap(
          const AccountScreen(),
          platform: TargetPlatform.iOS,
          user: user,
          entitlement: ent,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Unloud Member'), findsOneWidget);
      expect(find.text('Pro · Yearly'), findsOneWidget);
      expect(find.text('App Store'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Link Google account'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Link Google account'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Link Apple account'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Link Apple account'), findsOneWidget);
    });
  });
}
