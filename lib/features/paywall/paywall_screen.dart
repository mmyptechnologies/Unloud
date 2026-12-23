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

/// Screen 02. Prices come from [plansProvider] (fake now, the store in M7).
class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key, this.source});

  /// What opened the paywall (onboarding, rules, focus…), for analytics.
  final String? source;

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  String _plan = 'yearly';
  Map<BillingPlan, StoreProductInfo> _products = const {};

  @override
  void initState() {
    super.initState();
    Analytics.log('paywall_view', {'source': widget.source ?? 'app'});
    unawaited(_loadProducts());
  }

  Future<void> _loadProducts() async {
    if (!ref.read(deviceDataProvider)) return;
    final list = await ref.read(billingBackendProvider).loadProducts();
    if (!mounted || list.isEmpty) return;
    setState(() {
      _products = {for (final p in list) p.plan: p};
    });
  }

  void _later(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).comingLater)),
    );
  }

  void _close() => context.canPop() ? context.pop() : context.go(Routes.today);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final plans = ref.watch(plansProvider);
    final isIos = ref.watch(isIosProvider);
    final ent = ref.watch(entitlementProvider).value;
    final user = ref.watch(authUserProvider).value;
    final yearly = plans.firstWhere((p) => p.id == 'yearly');
    final monthly = plans.firstWhere((p) => p.id == 'monthly');
    final yearlyPrice = _products[BillingPlan.yearly]?.price ?? yearly.price;
    final monthlyPrice = _products[BillingPlan.monthly]?.price ?? monthly.price;
    final selected = _plan == 'yearly' ? yearly : monthly;
    final selectedPrice = _plan == 'yearly' ? yearlyPrice : monthlyPrice;
    final trialEligible =
        selected.hasTrial &&
        (!ref.watch(deviceDataProvider) || (ent?.isTrialEligible ?? true));
    final storeLabel = isIos ? 'App Store' : 'Google Play';
    final benefits = [
      (UIcons.block, l10n.benefitBlock),
      (UIcons.moon, l10n.benefitQuiet),
      (UIcons.timer, l10n.benefitLimits),
      (UIcons.benefitBars, l10n.benefitInsights),
    ];
    return Scaffold(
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
                onPressed: _close,
              ),
            ),
          ),
          const SizedBox(height: USpace.xl),
          Semantics(
            header: true,
            child: Text(
              l10n.paywallTitle,
              style: UText.headline.copyWith(color: UColors.ink),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Don't just go quiet — reclaim up to ~96 days every year to train, study, and build a better version of yourself.",
            style: UText.body.copyWith(color: UColors.muted),
          ),
          const SizedBox(height: USpace.section),
          for (final (icon, text) in benefits)
            Padding(
              padding: const EdgeInsets.only(bottom: USpace.lg),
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
          PlanOption(
            title: l10n.planYearly,
            subtitle: l10n.planYearlySub(yearly.perMonth ?? ''),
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
          const SizedBox(height: 0),
          PrimaryButton(
            label: trialEligible ? l10n.startTrial : l10n.continueLabel,
            onPressed: () async {
              final kind =
                  _plan == 'yearly' ? BillingPlan.yearly : BillingPlan.monthly;
              final product = _products[kind];
              if (ref.read(deviceDataProvider) && product != null) {
                await ref.read(billingBackendProvider).buy(product);
                return;
              }
              if (context.mounted) context.go(Routes.today);
            },
          ),
          Text(
            trialEligible
                ? 'Free for 3 days, then $selectedPrice/year. Auto-renews unless canceled at least 24 hours before the trial ends in $storeLabel.'
                : '$selectedPrice/${_plan == 'yearly' ? 'year' : 'month'}. Auto-renews until canceled anytime in $storeLabel.',
            textAlign: TextAlign.center,
            style: UText.small.copyWith(color: UColors.muted),
          ),
          if (user == null || user.isAnonymous)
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
                  await ref.read(billingBackendProvider).restore();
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
                  Uri.parse('https://mmyptechnologies.github.io/Unloud/privacy.html'),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
