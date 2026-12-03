import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../l10n/app_localizations.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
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
    );
  }
}
