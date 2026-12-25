import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unloud/core/theme/unloud_theme.dart';
import 'package:unloud/core/ui/u_icon.dart';
import 'package:unloud/data/auth_service.dart';
import 'package:unloud/data/billing_service.dart';
import 'package:unloud/data/device.dart';
import 'package:unloud/data/entitlement_service.dart';
import 'package:unloud/data/models.dart';
import 'package:unloud/data/providers.dart';
import 'package:unloud/features/account/account_screen.dart';
import 'package:unloud/features/account/auth_screen.dart';
import 'package:unloud/features/growth/challenges_provider.dart';
import 'package:unloud/features/growth/challenges_screen.dart';
import 'package:unloud/features/insights/screen_time_analysis_screen.dart';
import 'package:unloud/features/paywall/paywall_screen.dart';
import 'package:unloud/features/routines/routines_provider.dart';
import 'package:unloud/features/routines/routines_screen.dart';
import 'package:unloud/features/today/motivational_carousel.dart';
import 'package:unloud/l10n/app_localizations.dart';

class _TestAuthBackend extends StubAuthBackend {
  _TestAuthBackend({this.user, this.throwOnSignIn});

  final AuthUser? user;
  final AuthFailure? throwOnSignIn;

  String? signedInEmail;
  String? registeredEmail;
  String? registeredName;
  String? resetEmail;
  bool googleCalled = false;
  bool appleCalled = false;
  bool signedOut = false;
  bool deleted = false;

  @override
  AuthUser? get currentUser => user;

  @override
  Stream<AuthUser?> get authStateChanges => Stream.value(user);

  @override
  Future<AuthUser?> signInWithEmail(String email, String password) async {
    if (throwOnSignIn != null) throw throwOnSignIn!;
    signedInEmail = email.trim();
    return AuthUser(
      uid: 'u1',
      isAnonymous: false,
      email: signedInEmail,
      emailVerified: true,
      providerIds: const ['password'],
    );
  }

  @override
  Future<AuthUser?> registerWithEmail(
    String email,
    String password, {
    String? displayName,
  }) async {
    if (throwOnSignIn != null) throw throwOnSignIn!;
    registeredEmail = email.trim();
    registeredName = displayName?.trim();
    return AuthUser(
      uid: 'u2',
      isAnonymous: false,
      email: registeredEmail,
      displayName: registeredName,
      providerIds: const ['password'],
    );
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    resetEmail = email.trim();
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

  @override
  Future<void> signOut() async {
    signedOut = true;
  }

  @override
  Future<void> deleteAccount() async {
    deleted = true;
  }
}

class _TestBillingBackend extends StubBillingBackend {
  _TestBillingBackend({this.products = const []});
  final List<StoreProductInfo> products;
  StoreProductInfo? bought;
  bool restored = false;

  @override
  Future<List<StoreProductInfo>> loadProducts() async => products;

  @override
  Future<void> buy(StoreProductInfo product) async {
    bought = product;
  }

  @override
  Future<void> restore() async {
    restored = true;
  }
}

Widget _app(
  Widget home, {
  TargetPlatform platform = TargetPlatform.android,
  bool deviceData = false,
  SharedPreferences? prefs,
  AuthBackend? auth,
  AuthUser? user,
  EntitlementState? entitlement,
  BillingBackend? billing,
  TodayStats? todayStats,
}) =>
    ProviderScope(
      overrides: [
        platformProvider.overrideWithValue(platform),
        deviceDataProvider.overrideWithValue(deviceData),
        if (prefs != null) prefsProvider.overrideWithValue(prefs),
        authBackendProvider.overrideWithValue(
          auth ?? _TestAuthBackend(user: user),
        ),
        authUserProvider.overrideWith((_) => Stream.value(user)),
        if (entitlement != null)
          entitlementProvider.overrideWith((_) => Stream.value(entitlement)),
        if (billing != null) billingBackendProvider.overrideWithValue(billing),
        if (todayStats != null) todayStatsProvider.overrideWithValue(todayStats),
      ],
      child: MaterialApp(
        theme: unloudLightTheme(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Scenario A & B: Paywall funnel, purchase, restore & trialUsed', () {
    testWidgets('missing store products leave checkout open for retry', (
      tester,
    ) async {
      final billing = _TestBillingBackend();
      await tester.pumpWidget(
        _app(
          const PaywallScreen(),
          deviceData: true,
          user: const AuthUser(
            uid: 'u1',
            isAnonymous: false,
            email: 'member@unloud.app',
            providerIds: ['password'],
          ),
          billing: billing,
          entitlement: const EntitlementState(pro: false),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Start 3-day free trial'), findsNothing);
      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Store unavailable. Please try again.'), findsOneWidget);
      expect(billing.bought, isNull);
      expect(find.byType(PaywallScreen), findsOneWidget);
    });

    testWidgets('hides free trial when trialUsed=true on real device', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final billing = _TestBillingBackend(
        products: const [
          StoreProductInfo(
            id: BillingIds.yearly,
            plan: BillingPlan.yearly,
            price: '₹1,999',
            currencyCode: 'INR',
          ),
          StoreProductInfo(
            id: BillingIds.monthly,
            plan: BillingPlan.monthly,
            price: '₹249',
            currencyCode: 'INR',
          ),
        ],
      );
      await tester.pumpWidget(
        _app(
          const PaywallScreen(source: 'e2e', countryCodeOverride: 'IN'),
          deviceData: true,
          user: const AuthUser(
            uid: 'u1',
            isAnonymous: false,
            email: 'member@unloud.app',
            providerIds: ['password'],
          ),
          billing: billing,
          entitlement: const EntitlementState(pro: false, trialUsed: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('₹1,999'), findsOneWidget);
      expect(find.text('₹249'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Start 3-day free trial'), findsNothing);

      // Tap buy triggers billing backend
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(billing.bought?.id, BillingIds.yearly);

      // Tap restore triggers restore backend
      await tester.ensureVisible(find.text('Restore'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();
      expect(billing.restored, true);

      await tester.ensureVisible(find.byType(UIconButton).first);
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byType(UIconButton).first);
        await tester.pumpAndSettle();
      }
      expect(find.text('One-time offer: ₹99 / month'), findsOneWidget);
      await tester.ensureVisible(find.text('Claim ₹99/month offer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Claim ₹99/month offer'));
      await tester.pumpAndSettle();
      // promo99 must never silently fall back to charging the monthly product.
      expect(billing.bought?.id, BillingIds.yearly);
    });

    testWidgets('walks all 4 dismissal steps with clear copy', (tester) async {
      await tester.pumpWidget(
        _app(const PaywallScreen(source: 'e2e', countryCodeOverride: 'IN')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Start 3-day free trial'), findsOneWidget);
      await tester.tap(find.byType(UIconButton).first);
      await tester.pumpAndSettle();
      expect(find.text('Invest ~₹15/day in your future'), findsOneWidget);

      await tester.tap(find.byType(UIconButton).first);
      await tester.pumpAndSettle();
      expect(find.text('One-time offer: ₹99 / month'), findsOneWidget);

      await tester.tap(find.byType(UIconButton).first);
      await tester.pumpAndSettle();
      expect(find.text('Try Unloud Pro free for 3 days'), findsOneWidget);
      expect(find.text('Continue with limited free mode'), findsOneWidget);
    });
  });

  group('Scenario C: AuthScreen validation, sign-in, register, reset, error', () {
    testWidgets('validates empty email & short password', (tester) async {
      await tester.pumpWidget(_app(const AuthScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign in').last);
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(find.text('Use at least 6 characters.'), findsOneWidget);
    });

    testWidgets('shows forgot password guidance then sends reset', (
      tester,
    ) async {
      final auth = _TestAuthBackend();
      await tester.pumpWidget(_app(const AuthScreen(), auth: auth));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter your email address first, then tap Forgot password.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byType(TextFormField).first,
        'user@unloud.app',
      );
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(auth.resetEmail, 'user@unloud.app');
      expect(
        find.text('Password reset link sent to user@unloud.app.'),
        findsOneWidget,
      );
    });

    testWidgets('displays friendly AuthFailure message on bad password', (
      tester,
    ) async {
      final auth = _TestAuthBackend(
        throwOnSignIn: const AuthFailure(
          'wrong-password',
          'Incorrect email or password.',
        ),
      );
      await tester.pumpWidget(_app(const AuthScreen(), auth: auth));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'user@unloud.app',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.tap(find.text('Sign in').last);
      await tester.pumpAndSettle();
      expect(find.text('Incorrect email or password.'), findsOneWidget);
    });

    testWidgets('triggers Google & Apple sign-in (Apple iOS-only)', (
      tester,
    ) async {
      final auth = _TestAuthBackend();
      await tester.pumpWidget(
        _app(
          const AuthScreen(),
          platform: TargetPlatform.iOS,
          auth: auth,
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Continue with Google'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      expect(auth.googleCalled, true);

      await tester.scrollUntilVisible(
        find.text('Continue with Apple'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Continue with Apple'));
      await tester.pumpAndSettle();
      expect(auth.appleCalled, true);
    });
  });

  group('Scenario D: AccountScreen & Entitlement states', () {
    test('covers every ProStatus label and expiry check', () {
      final now = DateTime(2026, 12, 24);
      for (final entry in {
        'trial': 'Free trial',
        'active': 'Active',
        'grace': 'Grace period',
        'cancelled': 'Cancels at period end',
        'halted': 'Payment issue',
        'expired': 'Expired',
      }.entries) {
        final s = EntitlementState.fromUserDoc(
          {
            'pro': {
              'active': entry.key != 'expired',
              'status': entry.key,
              'currentPeriodEnd': Timestamp.fromDate(
                now.add(const Duration(days: 5)),
              ),
            },
          },
          now: now,
        );
        expect(s.statusLabel, entry.value);
      }
    });

    testWidgets('Guest state shows sign-in & upgrade options', (tester) async {
      await tester.pumpWidget(_app(const AccountScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Guest account'), findsOneWidget);
      expect(find.text('Sign in or create account'), findsOneWidget);
    });

    testWidgets('Delete account dialog cancels cleanly and confirms deletion', (
      tester,
    ) async {
      final auth = _TestAuthBackend(
        user: const AuthUser(
          uid: 'u1',
          isAnonymous: false,
          email: 'member@unloud.app',
          providerIds: ['password'],
        ),
      );
      await tester.pumpWidget(
        _app(
          const AccountScreen(),
          auth: auth,
          user: auth.user,
          entitlement: const EntitlementState(pro: true, status: 'active'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Delete account'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(auth.deleted, false);

      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete account').last);
      await tester.pumpAndSettle();
      expect(auth.deleted, true);
    });
  });

  group('Scenario E: Workout & Study reminders lifecycle', () {
    testWidgets('toggles, snoozes, marks done & missed', (tester) async {
      await tester.pumpWidget(_app(const RoutinesScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Snooze 10m').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Snoozed until'), findsOneWidget);

      await tester.tap(find.text('Mark done').first);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Done: 1 · Missed: 0 · Today: completed'),
        findsOneWidget,
      );

      await tester.tap(find.text('Missed').first);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Done: 1 · Missed: 1 · Today: missed'),
        findsOneWidget,
      );
    });

    test('RoutinesNotifier persists across reloads', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final c1 = ProviderContainer(
        overrides: [prefsProvider.overrideWithValue(prefs)],
      );
      c1.read(routinesProvider.notifier).addRoutine(
            const RoutineReminder(
              id: 'custom_1',
              kind: RoutineKind.study,
              title: 'DSA practice',
              minutesFromMidnight: 20 * 60,
              durationMinutes: 60,
              days: {1, 2, 3, 4, 5},
              enabled: true,
            ),
          );
      c1.dispose();

      final c2 = ProviderContainer(
        overrides: [prefsProvider.overrideWithValue(prefs)],
      );
      addTearDown(c2.dispose);
      expect(c2.read(routinesProvider).any((r) => r.id == 'custom_1'), true);
    });
  });

  group('Scenario F: Daily challenges filter, XP, level & badges', () {
    testWidgets('filters by category and toggles completion', (tester) async {
      await tester.pumpWidget(_app(const ChallengesScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Fitness'));
      await tester.pumpAndSettle();
      expect(find.text('Complete 30 push-ups'), findsOneWidget);
      expect(find.text('Read 10 pages'), findsNothing);

      await tester.tap(find.text('Complete 30 push-ups'));
      await tester.pumpAndSettle();
      expect(find.textContaining('35 / 150 XP'), findsOneWidget);

      // Re-tap reverses XP cleanly (never negative)
      await tester.tap(find.text('Complete 30 push-ups'));
      await tester.pumpAndSettle();
      expect(find.textContaining('0 / 150 XP'), findsOneWidget);
    });

    test('level 2 unlocks automatically at 150 XP', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final n = c.read(growthProvider.notifier);
      for (final ch in allDailyChallenges.where((e) => e.unlockLevel == 1)) {
        n.toggleChallenge(ch, now: DateTime(2026, 12, 24));
      }
      // Day 1 gives 140 XP; completing 1 challenge on Day 2 unlocks Level 2.
      n.toggleChallenge(
        allDailyChallenges.first,
        now: DateTime(2026, 12, 25),
      );
      final g = c.read(growthProvider);
      expect(g.xp, greaterThanOrEqualTo(150));
      expect(g.level, 2);
      expect(g.levelTitle, 'Builder');
      expect(g.badges.firstWhere((b) => b.id == 'level_2').unlocked, true);
    });
  });

  group('Scenario G: Screen-Time Analysis permission & real data', () {
    testWidgets('permission denied shows honest empty state & Continue button', (
      tester,
    ) async {
      const channel = MethodChannel('app.unloud/blocker');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'permissions') {
          return {
            'usageAccess': false,
            'overlay': false,
            'notifications': false,
            'battery': false,
            'serviceRunning': false,
          };
        }
        return null;
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      await tester.pumpWidget(
        _app(
          const ScreenTimeAnalysisScreen(),
          deviceData: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Usage access needed'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('switches savings projection between 30m, 1h, and 2h', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const ScreenTimeAnalysisScreen(),
          todayStats: const TodayStats(
            loudMinutes: 180,
            pickups: 42,
            perApp: {
              'com.instagram.android': 110,
              'com.google.android.youtube': 70,
            },
            blockedOpens: 5,
            streakDays: 3,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('3h 00m'), findsOneWidget);
      expect(find.textContaining('365 extra hours'), findsOneWidget);

      await tester.tap(find.text('2h/day'));
      await tester.pumpAndSettle();
      expect(find.textContaining('730 extra hours'), findsOneWidget);

      await tester.tap(find.text('30m/day'));
      await tester.pumpAndSettle();
      expect(find.textContaining('183 extra hours'), findsOneWidget);
    });
  });

  group('Scenario H: MotivationalCarousel swipe', () {
    testWidgets('swiping advances slide', (tester) async {
      await tester.pumpWidget(
        _app(const Scaffold(body: MotivationalCarousel(autoRotate: false))),
      );
      await tester.pumpAndSettle();
      expect(find.text('SCROLL LESS'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text('MEANINGFUL TIME'), findsOneWidget);
    });
  });
}
