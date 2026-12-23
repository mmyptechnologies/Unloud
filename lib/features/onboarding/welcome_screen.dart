import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../l10n/app_localizations.dart';
import '../growth/growth_model.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  USpace.screenX,
                  USpace.screenTop,
                  USpace.screenX,
                  USpace.section,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Spacer(),
                    Image.asset(
                      'assets/logo/png/unloud-icon-dark-1024.png',
                      width: 88,
                      height: 88,
                      semanticLabel: l10n.appName,
                    ),
                    const SizedBox(height: USpace.section),
                    Text(
                      l10n.appName.toLowerCase(),
                      style: UText.display.copyWith(color: UColors.ink),
                    ),
                    const SizedBox(height: USpace.md),
                    Text(l10n.tagline, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: USpace.lg),
                    Text(
                      coreVisionMessage,
                      style: UText.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: UColors.calm,
                      ),
                    ),
                    const SizedBox(height: USpace.md),
                    Container(
                      padding: const EdgeInsets.all(USpace.lg),
                      decoration: BoxDecoration(
                        color: UColors.chip,
                        borderRadius: BorderRadius.circular(URadius.card),
                        border: Border.all(color: UColors.hairline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RECLAIM UP TO ~96 DAYS EVERY YEAR',
                            style: UText.mono12Caps.copyWith(color: UColors.calm),
                          ),
                          const SizedBox(height: USpace.xs),
                          Text(
                            'Turn scrolling time into workouts, study, and discipline.',
                            style: UText.small.copyWith(color: UColors.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: USpace.lg),
                    const Spacer(),
                    PrimaryButton(
                      label: l10n.getStarted,
                      onPressed: () => context.push(Routes.onboardingUsage),
                    ),
                    if (kDebugMode)
                      Center(
                        child: TextLink(
                          label: l10n.designGallery,
                          onPressed: () => context.push(Routes.gallery),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
