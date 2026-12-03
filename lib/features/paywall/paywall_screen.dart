import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/ui/placeholder_screen.dart';
import '../../l10n/app_localizations.dart';

class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key, this.source});

  /// What opened the paywall (onboarding, rules, focus…), for analytics later.
  final String? source;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlaceholderScreen(
      title: l10n.screenPaywall,
      actions: [
        FilledButton(
          onPressed: () => context.go(Routes.today),
          child: Text(l10n.continueLabel),
        ),
      ],
    );
  }
}
