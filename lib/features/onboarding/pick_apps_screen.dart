import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/format.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/rows.dart';
import '../../core/ui/screen.dart';
import '../../core/platform/blocker_channel.dart';
import '../../core/platform/blocker_provider.dart';
import '../../core/ui/u_icon.dart';
import '../../data/device.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import 'onboarding_flow.dart';
import 'onboarding_header.dart';

/// Screen 01: pick loud apps, sorted by 7-day average usage.
class PickAppsScreen extends ConsumerWidget {
  const PickAppsScreen({super.key, this.editing = false});

  /// Opened from Rules after onboarding: back button instead of progress,
  /// Save goes back to Rules.
  final bool editing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isIosProvider) && ref.watch(deviceDataProvider)) {
      return _IosPickApps(editing: editing);
    }
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(installedAppsProvider);
    final apps = async.value ?? const [];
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
              editing ? const _BackHeader() : const OnboardingHeader(step: 2),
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
                    if (async.isLoading && apps.isEmpty)
                      Text(
                        l10n.loadingApps,
                        style: UText.small.copyWith(color: UColors.muted),
                      ),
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
                    label: editing ? l10n.saveLabel : l10n.continueLabel,
                    onPressed: picked.isEmpty
                        ? null
                        : () {
                            final rules = ref.read(rulesProvider.notifier);
                            rules.setLoudApps(
                              apps
                                  .where((a) => picked.contains(a.package))
                                  .map((a) => a.package),
                            );
                            if (editing) {
                              unawaited(rules.syncAndStart());
                              context.pop();
                            } else {
                              context.push(Routes.onboardingOverlay);
                            }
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

/// iPhone: Apple's picker instead of a list. Unloud only learns how many
/// apps and categories were picked, never which.
class _IosPickApps extends ConsumerStatefulWidget {
  const _IosPickApps({required this.editing});

  final bool editing;

  @override
  ConsumerState<_IosPickApps> createState() => _IosPickAppsState();
}

class _IosPickAppsState extends ConsumerState<_IosPickApps> {
  PickedCount _count = const PickedCount(0, 0, 0);

  BlockerChannel get _ch => ref.read(blockerChannelProvider);

  @override
  void initState() {
    super.initState();
    _ch.pickedCount().then((c) {
      if (mounted) setState(() => _count = c);
    });
  }

  Future<void> _pick() async {
    final c = await _ch.pickApps();
    if (mounted) setState(() => _count = c);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: UScreen(
        top: [
          widget.editing
              ? const _BackHeader()
              : const OnboardingHeader(step: 2),
          const SizedBox(height: USpace.xxl),
          Semantics(
            header: true,
            child: Text(
              l10n.pickTitle,
              style: UText.headline.copyWith(color: UColors.ink),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.pickIosBody,
            style: UText.body.copyWith(color: UColors.muted),
          ),
          const SizedBox(height: USpace.xl),
          if (!_count.isEmpty)
            Text(
              l10n.pickIosSummary(_count.apps, _count.categories),
              style: UText.mono14.copyWith(color: UColors.ink),
            ),
        ],
        bottom: [
          SecondaryButton(
            label: _count.isEmpty ? l10n.pickIosChoose : l10n.pickIosChange,
            onPressed: _pick,
          ),
          PrimaryButton(
            label: widget.editing ? l10n.saveLabel : l10n.continueLabel,
            onPressed: _count.isEmpty
                ? null
                : widget.editing
                ? () {
                    unawaited(ref.read(rulesProvider.notifier).syncAndStart());
                    context.pop();
                  }
                : () => finishOnboarding(context, ref),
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
    );
  }
}

/// Back button for the picker when it is opened from Rules.
class _BackHeader extends StatelessWidget {
  const _BackHeader();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Transform.translate(
          offset: const Offset(-10, 0),
          child: UIconButton(
            icon: UIcons.back,
            label: AppLocalizations.of(context).backLabel,
            onPressed: () => context.pop(),
          ),
        ),
      ),
    );
  }
}
