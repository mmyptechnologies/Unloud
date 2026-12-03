import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/onboarding_state.dart';
import '../../app/routes.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../l10n/app_localizations.dart';
import 'onboarding_header.dart';

/// Battery / autostart help. In onboarding it leads to the paywall; from
/// Settings it is a plain help page.
class KeepRunningScreen extends ConsumerWidget {
  const KeepRunningScreen({super.key, this.inOnboarding = true});

  final bool inOnboarding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: UScreen(
        top: [
          if (inOnboarding)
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
              l10n.keepRunningSteps,
              style: UText.mono13.copyWith(color: UColors.ink),
            ),
          ),
          const SizedBox(height: USpace.md),
          Text(
            l10n.keepRunningOem,
            style: UText.small.copyWith(color: UColors.muted),
          ),
        ],
        bottom: [
          if (inOnboarding)
            PrimaryButton(
              label: l10n.continueLabel,
              onPressed: () {
                ref.read(onboardingDoneProvider.notifier).complete();
                context.go('${Routes.paywall}?source=onboarding');
              },
            ),
        ],
      ),
    );
  }
}
