import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unloud/core/theme/unloud_theme.dart';
import 'package:unloud/core/ui/u_icon.dart';
import 'package:unloud/data/auth_service.dart';
import 'package:unloud/data/billing_service.dart';
import 'package:unloud/data/device.dart';
import 'package:unloud/data/entitlement_service.dart';
import 'package:unloud/features/paywall/paywall_screen.dart';
import 'package:unloud/l10n/app_localizations.dart';

class _SpyBilling extends StubBillingBackend {
  _SpyBilling({this.products = const []});
  final List<StoreProductInfo> products;
  StoreProductInfo? lastBought;

  @override
  Future<List<StoreProductInfo>> loadProducts() async => products;

  @override
  Future<void> buy(StoreProductInfo product) async {
    lastBought = product;
  }
}

Widget _wrap({
  required Widget child,
  bool deviceData = false,
  AuthUser? user,
  EntitlementState? entitlement,
  BillingBackend? billing,
}) =>
    ProviderScope(
      overrides: [
        deviceDataProvider.overrideWithValue(deviceData),
        authUserProvider.overrideWith((_) => Stream.value(user)),
        if (entitlement != null)
          entitlementProvider.overrideWith((_) => Stream.value(entitlement)),
        if (billing != null) billingBackendProvider.overrideWithValue(billing),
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
  const signedInMember = AuthUser(
    uid: 'u1',
    isAnonymous: false,
    email: 'member@unloud.app',
    providerIds: ['password'],
  );

  test('BillingIds maps promo99 distinctly from monthly', () {
    expect(BillingIds.planFor(BillingIds.promo99), BillingPlan.promo99);
    expect(BillingIds.planFor(BillingIds.monthly), BillingPlan.monthly);
    expect(BillingIds.planFor(BillingIds.yearly), BillingPlan.yearly);
    expect(BillingIds.idFor(BillingPlan.promo99), 'unloud_pro_promo_99');
  });

  test('LocalizedPricing formats INR for India and USD internationally', () {
    final inr = LocalizedPricing.forCountry(countryCode: 'IN');
    expect(inr.isIndia, true);
    expect(inr.currencyCode, 'INR');
    expect(inr.dailyFramingDisplay, '₹15/day');
    expect(inr.promoMonthlyDisplay, '₹99');
    expect(inr.promoDailyDisplay, '₹3.30/day');

    final usd = LocalizedPricing.forCountry(countryCode: 'US');
    expect(usd.isIndia, false);
    expect(usd.currencyCode, 'USD');
    expect(usd.dailyFramingDisplay, r'$0.49/day');
    expect(usd.promoMonthlyDisplay, r'$1.99');
    expect(usd.promoDailyDisplay, r'$0.07/day');
  });

  testWidgets('Step 3 promo99 NEVER falls back to monthly (₹99 vs ₹499 fix)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final billing = _SpyBilling(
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
          price: '₹499',
          currencyCode: 'INR',
        ),
      ],
    );

    await tester.pumpWidget(
      _wrap(
        child: const PaywallScreen(countryCodeOverride: 'IN'),
        deviceData: true,
        user: signedInMember,
        billing: billing,
        entitlement: const EntitlementState(pro: false),
      ),
    );
    await tester.pumpAndSettle();

    // Advance Step 1 -> Step 2 -> Step 3
    await tester.tap(find.byType(UIconButton).first);
    await tester.pumpAndSettle();
    expect(find.text('Invest ~₹15/day in your future'), findsOneWidget);

    await tester.tap(find.byType(UIconButton).first);
    await tester.pumpAndSettle();
    expect(find.text('One-time offer: ₹99 / month'), findsOneWidget);

    // Tapping Claim ₹99/month must NOT buy the ₹499 monthly product.
    await tester.tap(find.text('Claim ₹99/month offer'));
    await tester.pumpAndSettle();
    expect(billing.lastBought, isNull);
    expect(
      find.textContaining('not active in the store yet. No charge was made.'),
      findsOneWidget,
    );
  });

  testWidgets('Mandatory auth blocks guest payment on real device', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final billing = _SpyBilling(
      products: const [
        StoreProductInfo(
          id: BillingIds.yearly,
          plan: BillingPlan.yearly,
          price: r'$29.99',
          currencyCode: 'USD',
        ),
      ],
    );

    await tester.pumpWidget(
      _wrap(
        child: const PaywallScreen(countryCodeOverride: 'US'),
        deviceData: true,
        user: const AuthUser(uid: 'anon', isAnonymous: true),
        billing: billing,
        entitlement: const EntitlementState(pro: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(r'$29.99'), findsOneWidget);
    await tester.tap(find.text('Start 3-day free trial'));
    await tester.pumpAndSettle();
    expect(billing.lastBought, isNull);
    expect(
      find.text('Please sign in first to link your subscription.'),
      findsOneWidget,
    );
  });

  testWidgets('Step 4 hides close & free-mode bypass when !pro on device', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _wrap(
        child: const PaywallScreen(countryCodeOverride: 'US'),
        deviceData: true,
        user: signedInMember,
        entitlement: const EntitlementState(pro: false),
      ),
    );
    await tester.pumpAndSettle();

    // Advance to Step 4
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byType(UIconButton).first);
      await tester.pumpAndSettle();
    }
    expect(find.text('3-DAY FREE TRIAL'), findsOneWidget);
    expect(find.text('Try Unloud Pro free for 3 days'), findsOneWidget);
    expect(find.byType(UIconButton), findsNothing);
    expect(find.text('Continue with limited free mode'), findsNothing);
  });
}
