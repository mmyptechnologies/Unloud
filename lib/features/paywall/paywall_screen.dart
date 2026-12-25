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
/// 1. Main offer (Yearly / Monthly)
/// 2. Dismissal 1 -> Motivational daily-value offer (~₹15/day)
/// 3. Dismissal 2 -> Special one-time offer (₹99/month, ~₹3.30/day)
/// 4. Dismissal 3 -> 3-day free trial with visible countdown & clear terms
enum PaywallStep { main, dailyValue, promo99, freeTrial }

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key, this.source});

  final String? source;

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
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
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

  void _storeError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Store unavailable. Please try again.')),
    );
  }

  void _later(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).comingLater)),
    );
  }

  void _exitPaywall() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.today);
    }
  }

  void _onDismissPressed() {
    switch (_step) {
      case PaywallStep.main:
        if (ref.read(deviceDataProvider) &&
            !_products.containsKey(BillingPlan.yearly)) {
          return _exitPaywall();
        }
        Analytics.log('paywall_step', {'step': 'daily_value'});
        setState(() => _step = PaywallStep.dailyValue);
      case PaywallStep.dailyValue:
        if (ref.read(deviceDataProvider) &&
            !_products.containsKey(BillingPlan.monthly)) {
          return _exitPaywall();
        }
        Analytics.log('paywall_step', {'step': 'promo_99'});
        setState(() => _step = PaywallStep.promo99);
      case PaywallStep.promo99:
        if (ref.read(deviceDataProvider)) return _exitPaywall();
        Analytics.log('paywall_step', {'step': 'free_trial'});
        setState(() => _step = PaywallStep.freeTrial);
      case PaywallStep.freeTrial:
        Analytics.log('paywall_step', {'step': 'closed'});
        _exitPaywall();
    }
  }

  Future<void> _startPurchase(BillingPlan kind) async {
    final product = _products[kind];
    if (ref.read(deviceDataProvider)) {
      if (product == null) {
        _storeError();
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
    if (context.mounted) _exitPaywall();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final plans = ref.watch(plansProvider);
    final isIos = ref.watch(isIosProvider);
    final live = ref.watch(deviceDataProvider);
    ref.listen(entitlementProvider, (previous, next) {
      if (live && previous?.value?.pro != true && next.value?.pro == true) {
        _exitPaywall();
      }
    });
    final user = ref.watch(authUserProvider).value;
    final yearly = plans.firstWhere((p) => p.id == 'yearly');
    final monthly = plans.firstWhere((p) => p.id == 'monthly');
    final yearlyPrice =
        _products[BillingPlan.yearly]?.price ?? (live ? '—' : yearly.price);
    final monthlyPrice =
        _products[BillingPlan.monthly]?.price ?? (live ? '—' : monthly.price);
    final selected = _plan == 'yearly' ? yearly : monthly;
    final selectedPrice = _plan == 'yearly' ? yearlyPrice : monthlyPrice;
    // The current store adapter has no trial offer or eligibility information.
    final trialEligible = !live && selected.hasTrial;
    final storeLabel = isIos ? 'App Store' : 'Google Play';

    final (
      headline,
      subtitle,
      ctaLabel,
      finePrint,
      ctaAction,
      dismissLabel,
    ) = switch (_step) {
      PaywallStep.main => (
        l10n.paywallTitle,
        'Reclaim up to ~96 days every year for your goals.',
        trialEligible ? l10n.startTrial : l10n.continueLabel,
        trialEligible
            ? 'Free for 3 days, then $selectedPrice/year. Auto-renews unless canceled at least 24 hours before the trial ends in $storeLabel.'
            : '$selectedPrice/${_plan == 'yearly' ? 'year' : 'month'}. Auto-renews until canceled anytime in $storeLabel.',
        () => _startPurchase(
          _plan == 'yearly' ? BillingPlan.yearly : BillingPlan.monthly,
        ),
        null,
      ),
      PaywallStep.dailyValue => (
        live ? 'Choose a year of Unloud Pro' : 'Invest ~₹15/day in your future',
        'Skip one small snack a day and unlock blocking, routines, challenges, and screen-time coaching all year.',
        'Unlock Unloud Pro',
        '$yearlyPrice/year auto-renews until canceled anytime in $storeLabel.',
        () => _startPurchase(BillingPlan.yearly),
        'Not now',
      ),
      PaywallStep.promo99 => (
        live
            ? 'Monthly plan: $monthlyPrice / month'
            : 'One-time offer: ₹99 / month',
        live ? 'Get the same Pro features with monthly billing.' : 'That is just ~₹3.30/day to build discipline, protect your focus, and reclaim hours every single week.',
        live ? 'Choose monthly' : 'Claim ₹99/month offer',
        '$monthlyPrice/month billed monthly. Auto-renews until canceled anytime in $storeLabel.',
        () => _startPurchase(BillingPlan.monthly),
        live ? 'Continue with limited free mode' : 'Decline one-time offer',
      ),
      PaywallStep.freeTrial => (
        'Try Unloud free for 3 days',
        'Start with zero commitment. See your remaining trial timer inside the app and get notified before it ends.',
        'Start 3-day free trial',
        'Free for 3 days, then $yearlyPrice/year unless canceled at least 24 hours before the trial ends in $storeLabel.',
        () => _startPurchase(BillingPlan.yearly),
        'Continue with limited free mode',
      ),
    };

    final benefits = [
      (UIcons.block, l10n.benefitBlock),
      (UIcons.moon, l10n.benefitQuiet),
      (UIcons.timer, l10n.benefitLimits),
      (UIcons.benefitBars, l10n.benefitInsights),
    ];

    return PopScope(
      canPop:
          _step == PaywallStep.freeTrial ||
          (live && _step == PaywallStep.promo99),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onDismissPressed();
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
            Align(
              alignment: Alignment.centerRight,
              child: Transform.translate(
                offset: const Offset(10, 0),
                child: UIconButton(
                  icon: UIcons.close,
                  size: 20,
                  label: l10n.closeLabel,
                  onPressed: _onDismissPressed,
                ),
              ),
            ),
            const SizedBox(height: USpace.lg),
            Semantics(
              header: true,
              child: Text(
                headline,
                style: UText.headline.copyWith(color: UColors.ink),
              ),
            ),
            const SizedBox(height: 10),
            Text(subtitle, style: UText.body.copyWith(color: UColors.muted)),
            const SizedBox(height: USpace.xl),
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
                subtitle: live
                    ? 'Billed annually'
                    : l10n.planYearlySub(yearly.perMonth ?? ''),
                price: yearlyPrice,
                selected: _plan == 'yearly',
                onTap: () {
                  Analytics.log('plan_selected', {'plan': 'yearly'});
                  setState(() => _plan = 'yearly');
                },
              ),
              PlanOption(
                title: l10n.planMonthly,
                subtitle: l10n.planMonthlySub,
                price: monthlyPrice,
                selected: _plan == 'monthly',
                onTap: () {
                  Analytics.log('plan_selected', {'plan': 'monthly'});
                  setState(() => _plan = 'monthly');
                },
              ),
            ],
            PrimaryButton(label: ctaLabel, onPressed: ctaAction),
            Text(
              finePrint,
              textAlign: TextAlign.center,
              style: UText.small.copyWith(color: UColors.muted),
            ),
            if (dismissLabel != null)
              Center(
                child: TextLink(
                  label: dismissLabel,
                  onPressed: _onDismissPressed,
                ),
              ),
            if (_step == PaywallStep.main && (user == null || user.isAnonymous))
              Center(
                child: TextLink(
                  label: 'Already subscribed? Sign in',
                  onPressed: () => context.push(Routes.auth),
                ),
              ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: USpace.xl,
              children: [
                TextLink(
                  label: l10n.restore,
                  onPressed: () async {
                    if (!ref.read(deviceDataProvider)) {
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Checking store purchases…'),
                        ),
                      );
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
