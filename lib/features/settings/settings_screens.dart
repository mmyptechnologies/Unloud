import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/ui/placeholder_screen.dart';
import '../../l10n/app_localizations.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlaceholderScreen(
      title: l10n.screenSettings,
      actions: [
        OutlinedButton(
          onPressed: () => context.push(Routes.billingInfo),
          child: Text(l10n.screenBillingInfo),
        ),
      ],
    );
  }
}

class BillingInfoScreen extends StatelessWidget {
  const BillingInfoScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      PlaceholderScreen(title: AppLocalizations.of(context).screenBillingInfo);
}
