import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/platform/blocker_provider.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../data/device.dart';
import '../../l10n/app_localizations.dart';
import 'onboarding_flow.dart';
import 'onboarding_header.dart';

/// Phone makers that close background apps, and their autostart steps.
enum Oem { xiaomi, oppo, vivo, samsung, oneplus, other }

Oem oemFor(String? manufacturer) => switch (manufacturer?.toLowerCase()) {
  'xiaomi' || 'redmi' || 'poco' => Oem.xiaomi,
  'oppo' || 'realme' => Oem.oppo,
  'vivo' || 'iqoo' => Oem.vivo,
  'samsung' => Oem.samsung,
  'oneplus' => Oem.oneplus,
  _ => Oem.other,
};

final _oemProvider = FutureProvider<Oem>((ref) async {
  if (!ref.watch(deviceDataProvider)) return Oem.other;
  return oemFor(await ref.read(blockerChannelProvider).manufacturer());
});

/// Battery / autostart help. In onboarding it leads to the paywall; from
/// Settings it is a plain help page.
class KeepRunningScreen extends ConsumerStatefulWidget {
  const KeepRunningScreen({super.key, this.inOnboarding = true});

  final bool inOnboarding;

  @override
  ConsumerState<KeepRunningScreen> createState() => _KeepRunningState();
}

class _KeepRunningState extends ConsumerState<KeepRunningScreen> {
  late final AppLifecycleListener _life;
  bool? _unrestricted;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _check);
    _check();
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    if (!ref.read(deviceDataProvider)) return;
    final p = await ref.read(blockerChannelProvider).permissions();
    if (mounted) setState(() => _unrestricted = p.batteryUnrestricted);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final device = ref.watch(deviceDataProvider);
    final oem = ref.watch(_oemProvider).value ?? Oem.other;
    final steps = switch (oem) {
      Oem.xiaomi => l10n.keepRunningXiaomi,
      Oem.oppo => l10n.keepRunningOppo,
      Oem.vivo => l10n.keepRunningVivo,
      Oem.samsung => l10n.keepRunningSamsung,
      Oem.oneplus => l10n.keepRunningOnePlus,
      Oem.other => l10n.keepRunningSteps,
    };
    final ch = ref.read(blockerChannelProvider);
    return Scaffold(
      body: UScreen(
        top: [
          if (widget.inOnboarding)
            const OnboardingHeader(step: 2)
          else
            Align(
              alignment: Alignment.centerLeft,
              child: Transform.translate(
                offset: const Offset(-10, 0),
                child: UIconButton(
                  icon: UIcons.back,
                  label: l10n.backLabel,
                  onPressed: () => context.pop(),
                ),
              ),
            ),
          const SizedBox(height: USpace.xxl),
          const UIcon(UIcons.goQuiet, size: 32, color: UColors.calm),
          const SizedBox(height: USpace.xl),
          Semantics(
            header: true,
            child: Text(
              l10n.keepRunningTitle,
              style: UText.headline.copyWith(color: UColors.ink),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.keepRunningBody,
            style: UText.body.copyWith(color: UColors.muted),
          ),
          const SizedBox(height: USpace.xl),
          Container(
            padding: const EdgeInsets.all(USpace.lg),
            decoration: BoxDecoration(
              color: UColors.surface,
              borderRadius: BorderRadius.circular(URadius.card),
            ),
            child: Text(
              steps,
              style: UText.mono13.copyWith(color: UColors.ink),
            ),
          ),
          if (oem == Oem.other) ...[
            const SizedBox(height: USpace.md),
            Text(
              l10n.keepRunningOem,
              style: UText.small.copyWith(color: UColors.muted),
            ),
          ],
          if (device) ...[
            const SizedBox(height: USpace.xl),
            if (_unrestricted == true)
              Row(
                children: [
                  const UIcon(UIcons.check, size: 16, color: UColors.calm),
                  const SizedBox(width: USpace.sm),
                  Expanded(
                    child: Text(
                      l10n.keepRunningAllowed,
                      style: UText.body.copyWith(color: UColors.calm),
                    ),
                  ),
                ],
              )
            else
              SecondaryButton(
                label: l10n.keepRunningAllow,
                onPressed: () => ch.openSettings('battery'),
              ),
            if (oem != Oem.other) ...[
              const SizedBox(height: USpace.md),
              SecondaryButton(
                label: l10n.keepRunningOpenAutostart,
                onPressed: () async {
                  // Falls back to the app's own settings page.
                  if (!await ch.openAutostart()) {
                    await ch.openSettings('appDetails');
                  }
                },
              ),
            ],
          ],
        ],
        bottom: [
          if (widget.inOnboarding)
            PrimaryButton(
              label: l10n.continueLabel,
              onPressed: () => finishOnboarding(context, ref),
            ),
        ],
      ),
    );
  }
}
