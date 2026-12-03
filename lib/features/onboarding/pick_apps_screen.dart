import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/format.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/rows.dart';
import '../../core/ui/u_icon.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import 'onboarding_header.dart';

/// Screen 01: pick loud apps, sorted by 7-day average usage.
class PickAppsScreen extends ConsumerWidget {
  const PickAppsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final apps = ref.watch(installedAppsProvider);
    final picked = ref.watch(pickedAppsProvider);
    final total = apps
        .where((a) => picked.contains(a.package))
        .fold<int>(0, (s, a) => s + a.avgMinutesPerDay);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            USpace.screenX,
            USpace.screenTop - 24,
            USpace.screenX,
            USpace.screenBottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const OnboardingHeader(step: 2),
              Expanded(
                // The list scrolls; the footer stays pinned like the design.
                child: ListView(
                  padding: const EdgeInsets.only(top: USpace.xxl),
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.pickTitle,
                        style: UText.headline.copyWith(color: UColors.ink),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.pickBody,
                      style: UText.body.copyWith(color: UColors.muted),
                    ),
                    const SizedBox(height: USpace.xl),
                    HairlineList(
                      children: [
                        for (final a in apps)
                          SelectRow(
                            title: a.label,
                            subtitle: l10n.pickPerDay(
                              formatMinutes(a.avgMinutesPerDay),
                            ),
                            selected: picked.contains(a.package),
                            onChanged: (_) => ref
                                .read(pickedAppsProvider.notifier)
                                .toggle(a.package),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: USpace.lg),
              Column(
                spacing: USpace.md,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          l10n.pickSelected(picked.length),
                          style: UText.caption.copyWith(color: UColors.muted),
                        ),
                      ),
                      if (picked.isNotEmpty)
                        Text(
                          l10n.pickPerDay(formatMinutes(total)),
                          style: UText.mono14.copyWith(color: UColors.loud),
                        ),
                    ],
                  ),
                  PrimaryButton(
                    label: l10n.continueLabel,
                    onPressed: picked.isEmpty
                        ? null
                        : () {
                            ref
                                .read(rulesProvider.notifier)
                                .setLoudApps(
                                  apps
                                      .where((a) => picked.contains(a.package))
                                      .map((a) => a.package),
                                );
                            context.push(Routes.onboardingOverlay);
                          },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const UIcon(UIcons.lock, size: 14, color: UColors.muted),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          l10n.privacyLine,
                          style: UText.small.copyWith(color: UColors.muted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
