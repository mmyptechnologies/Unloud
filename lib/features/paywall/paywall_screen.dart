import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/routes.dart';
import '../../core/analytics.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/choice_widgets.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../data/auth_service.dart';
import '../../data/billing_service.dart';
import '../../data/device.dart';
import '../../data/entitlement_service.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';

/// Four-step conversion funnel:
/// 1. Main offer (Yearly / Monthly — localized INR / USD)
/// 2. Dismissal 1 -> Daily-value offer (₹15/day or $0.49/day)
/// 3. Dismissal 2 -> One-time offer (₹99/mo or $1.99/mo — strict promo SKU only)
/// 4. Dismissal 3 -> Redesigned 3-day free trial (non-bypassable on device when !pro)
enum PaywallStep { main, dailyValue, promo99, freeTrial }

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key, this.source, this.countryCodeOverride});

  final String? source;
  final String? countryCodeOverride;

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  PaywallStep _step = PaywallStep.main;
  String _plan = 'yearly';
  Map<BillingPlan, StoreProductInfo> _products = const {};
  late final StreamSubscription<String> _billingErrors;

  @override
  void initState() {
    super.initState();
    _billingErrors = ref.read(billingErrorsProvider).stream.listen((message) {
      if (mounted) _msg(context, message);
    });
    Analytics.log('paywall_view', {'source': widget.source ?? 'app'});
    unawaited(_loadProducts());
  }

  @override
  void dispose() {
    unawaited(_billingErrors.cancel());
    super.dispose();
  }

  Future<void> _loadProducts() async {
    if (!ref.read(deviceDataProvider)) return;
    List<StoreProductInfo> list;
    try {
      list = await ref.read(billingBackendProvider).loadProducts();
    } catch (_) {
      if (mounted) _storeError();
      return;
    }
    if (!mounted) return;
    setState(() {
      _products = {for (final p in list) p.plan: p};
      if (!_products.containsKey(BillingPlan.yearly) &&
          _products.containsKey(BillingPlan.monthly)) {
        _plan = 'monthly';
      }
    });
  }

  void _msg(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _storeError() => _msg(context, 'Store unavailable. Please try again.');

  void _later(BuildContext context) =>
      _msg(context, AppLocalizations.of(context).comingLater);

  void _exitPaywall() {
    if (GoRouter.maybeOf(context)?.canPop() ?? false) {
      context.pop();
    } else if (GoRouter.maybeOf(context) != null) {
      context.go(Routes.today);
    }
  }

  void _onDismissPressed({required bool allowExit}) {
    switch (_step) {
      case PaywallStep.main:
        Analytics.log('paywall_step', {'step': 'daily_value'});
        setState(() => _step = PaywallStep.dailyValue);
      case PaywallStep.dailyValue:
        Analytics.log('paywall_step', {'step': 'promo_99'});
        setState(() => _step = PaywallStep.promo99);
      case PaywallStep.promo99:
        Analytics.log('paywall_step', {'step': 'free_trial'});
        setState(() => _step = PaywallStep.freeTrial);
      case PaywallStep.freeTrial:
        if (!allowExit) {
          _msg(
            context,
            'Activate your 3-day free trial or sign in to an active Unloud Pro account to continue.',
          );
          return;
        }
        Analytics.log('paywall_step', {'step': 'closed'});
        _exitPaywall();
    }
  }

  /// Enforces mandatory sign-in before any real payment and prevents SKU
  /// price mismatches (Step 3 strictly requires `BillingIds.promo99`).
  Future<void> _startPurchase(BillingPlan kind) async {
    final deviceMode = ref.read(deviceDataProvider);
    final user = ref.read(authUserProvider).value;

    // 1. Mandatory authentication before payment on real devices.
    if (deviceMode && (user == null || user.isAnonymous)) {
      _msg(context, 'Please sign in first to link your subscription.');
      final ret = Uri.encodeComponent('${Routes.paywall}?source=auth');
      if (GoRouter.maybeOf(context) != null) {
        context.push('${Routes.auth}?returnTo=$ret');
      }
      return;
    }

    // 2. Strict SKU lookup — NEVER fall back from promo99 to monthly/yearly!
    final product = _products[kind];
    if (deviceMode) {
      if (product == null) {
        final message = kind == BillingPlan.promo99
            ? 'This promotional offer is not active in the store yet. No charge was made.'
            : 'Store unavailable. Please try again.';
        _msg(context, message);
        await _loadProducts();
        return;
      }
      try {
        await ref.read(billingBackendProvider).buy(product);
      } catch (_) {
        if (mounted) _storeError();
      }
      return;
    }

    if (mounted) _exitPaywall();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isIos = ref.watch(isIosProvider);
    final deviceMode = ref.watch(deviceDataProvider);
    ref.listen(entitlementProvider, (previous, next) {
      if (deviceMode && previous?.value?.pro != true && next.value?.pro == true) {
        _exitPaywall();
      }
    });
    final ent = ref.watch(entitlementProvider).value;
    final user = ref.watch(authUserProvider).value;
    final isPro = ent?.pro ?? false;

    final pricing = LocalizedPricing.forCountry(
      countryCode: widget.countryCodeOverride,
      yearlyProduct: _products[BillingPlan.yearly],
      monthlyProduct: _products[BillingPlan.monthly],
      promoProduct: _products[BillingPlan.promo99],
    );

    final yearlyPrice = pricing.yearlyDisplay;
    final monthlyPrice = pricing.monthlyDisplay;
    final selectedPrice = _plan == 'yearly' ? yearlyPrice : monthlyPrice;
    final trialEligible = !deviceMode || (ent?.isTrialEligible ?? true);
    final storeLabel = isIos ? 'App Store' : 'Google Play';
    // On real devices, Step 4 cannot be bypassed without an active plan/trial.
    final allowFinalExit = !deviceMode || isPro;

    final (
      badge,
      headline,
      subtitle,
      ctaLabel,
      finePrint,
      ctaAction,
      dismissLabel,
    ) = switch (_step) {
      PaywallStep.main => (
          null,
          l10n.paywallTitle,
          'Reclaim up to ~96 days every year for your goals.',
          trialEligible ? l10n.startTrial : l10n.continueLabel,
          trialEligible
              ? 'Free for 3 days, then $selectedPrice/${_plan == 'yearly' ? 'year' : 'month'}. Auto-renews unless canceled at least 24 hours before the trial ends in $storeLabel.'
              : '$selectedPrice/${_plan == 'yearly' ? 'year' : 'month'}. Auto-renews until canceled anytime in $storeLabel.',
          () => _startPurchase(
                _plan == 'yearly' ? BillingPlan.yearly : BillingPlan.monthly,
              ),
          null,
        ),
      PaywallStep.dailyValue => (
          'DAILY INVESTMENT',
          'Invest ~${pricing.dailyFramingDisplay} in your future',
          'Unlock distraction blocking, workout & study coach, daily challenges, and screen-time analytics all year.',
          'Unlock Unloud Pro',
          '$yearlyPrice/year billed annually. Auto-renews until canceled anytime in $storeLabel.',
          () => _startPurchase(BillingPlan.yearly),
          'Not now',
        ),
      PaywallStep.promo99 => (
          'LIMITED ONE-TIME OFFER',
          'One-time offer: ${pricing.promoMonthlyDisplay} / month',
          'Just ~${pricing.promoDailyDisplay} to build discipline, protect your focus, and reclaim hours every week.',
          'Claim ${pricing.promoMonthlyDisplay}/month offer',
          'One-time promo SKU (${BillingIds.promo99}): ${pricing.promoMonthlyDisplay}/month billed monthly. Exact amount confirmed at $storeLabel checkout.',
          () => _startPurchase(BillingPlan.promo99),
          'Decline one-time offer',
        ),
      PaywallStep.freeTrial => (
          '3-DAY FREE TRIAL',
          'Try Unloud Pro free for 3 days',
          'Experience every Pro feature risk-free. Track your saved hours, crush daily challenges, and build lasting discipline — with full reminder notice before your trial ends.',
          'Start 3-day free trial',
          'Free for 3 days, then $yearlyPrice/year unless canceled at least 24 hours before the trial ends in $storeLabel.',
          () => _startPurchase(BillingPlan.yearly),
          allowFinalExit ? 'Continue with limited free mode' : null,
        ),
    };

    final benefits = [
      (UIcons.block, l10n.benefitBlock),
      (UIcons.moon, 'Workout & study coach with recurring reminders'),
      (UIcons.timer, 'Daily challenges, XP levels, streaks & badges'),
      (UIcons.benefitBars, 'Real-data screen-time & savings analysis'),
    ];

    final showCloseButton = !(_step == PaywallStep.freeTrial && !allowFinalExit);

    return PopScope(
      canPop: allowFinalExit && _step == PaywallStep.freeTrial,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onDismissPressed(allowExit: allowFinalExit);
      },
      child: Scaffold(
        body: UScreen(
          padding: const EdgeInsets.fromLTRB(
            USpace.screenX,
            USpace.screenTop,
            USpace.screenX,
            USpace.xxl,
          ),
          bottomGap: 10,
          top: [
            if (showCloseButton)
              Align(
                alignment: Alignment.centerRight,
                child: Transform.translate(
                  offset: const Offset(10, 0),
                  child: UIconButton(
                    icon: UIcons.close,
                    size: 20,
                    label: l10n.closeLabel,
                    onPressed: () =>
                        _onDismissPressed(allowExit: allowFinalExit),
                  ),
                ),
              ),
            if (badge != null) ...[
              const SizedBox(height: USpace.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: USpace.md,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: UColors.calm.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(URadius.pill),
                ),
                child: Text(
                  badge,
                  style: UText.mono12Caps.copyWith(color: UColors.calm),
                ),
              ),
            ],
            const SizedBox(height: USpace.md),
            Semantics(
              header: true,
              child: Text(
                headline,
                style: UText.headline.copyWith(color: UColors.ink),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              style: UText.body.copyWith(color: UColors.muted),
            ),
            const SizedBox(height: USpace.lg),
            for (final (icon, text) in benefits)
              Padding(
                padding: const EdgeInsets.only(bottom: USpace.md),
                child: Row(
                  children: [
                    UIcon(icon, size: 20, color: UColors.calm),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        text,
                        style: UText.body.copyWith(
                          color: UColors.ink,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          bottom: [
            if (_step == PaywallStep.main) ...[
              PlanOption(
                title: l10n.planYearly,
                subtitle: deviceMode
                    ? 'Billed annually · ${pricing.dailyFramingDisplay}'
                    : 'Best value · ${pricing.dailyFramingDisplay}',
                price: yearlyPrice,
                selected: _plan == 'yearly',
                onTap: () {
                  Analytics.log('plan_selected', {
                    'plan': 'yearly',
                    'currency': pricing.currencyCode,
                  });
                  setState(() => _plan = 'yearly');
                },
              ),
              PlanOption(
                title: l10n.planMonthly,
                subtitle: l10n.planMonthlySub,
                price: monthlyPrice,
                selected: _plan == 'monthly',
                onTap: () {
                  Analytics.log('plan_selected', {
                    'plan': 'monthly',
                    'currency': pricing.currencyCode,
                  });
                  setState(() => _plan = 'monthly');
                },
              ),
            ],
            PrimaryButton(
              label: ctaLabel,
              onPressed: ctaAction,
            ),
            Text(
              finePrint,
              textAlign: TextAlign.center,
              style: UText.small.copyWith(color: UColors.muted),
            ),
            if (dismissLabel != null)
              Center(
                child: TextLink(
                  label: dismissLabel,
                  onPressed: () =>
                      _onDismissPressed(allowExit: allowFinalExit),
                ),
              ),
            if (user == null || user.isAnonymous)
              Center(
                child: TextLink(
                  label: 'Already subscribed? Sign in',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(
                        '${Routes.auth}?returnTo=${Uri.encodeComponent(Routes.paywall)}',
                      );
                    }
                  },
                ),
              ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: USpace.xl,
              children: [
                TextLink(
                  label: l10n.restore,
                  onPressed: () async {
                    if (!deviceMode) {
                      _later(context);
                      return;
                    }
                    try {
                      await ref.read(billingBackendProvider).restore();
                    } catch (_) {
                      if (mounted) _storeError();
                      return;
                    }
                    if (context.mounted) {
                      _msg(context, 'Checking store purchases…');
                    }
                  },
                ),
                TextLink(
                  label: l10n.terms,
                  onPressed: () => launchUrl(
                    Uri.parse(
                      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/',
                    ),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                TextLink(
                  label: l10n.privacy,
                  onPressed: () => launchUrl(
                    Uri.parse(
                      'https://mmyptechnologies.github.io/Unloud/privacy.html',
                    ),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
