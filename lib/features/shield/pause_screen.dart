import 'package:material_ui/material_ui.dart';

import '../../core/ui/placeholder_screen.dart';
import '../../l10n/app_localizations.dart';

/// The blocked-app pause screen. Runs in the separate "shield" engine
/// (see lib/shield_main.dart); M2/M4 wire it to `shieldContext`.
class PauseScreen extends StatelessWidget {
  const PauseScreen({super.key});

  @override
  Widget build(BuildContext context) => PlaceholderScreen(
    title: AppLocalizations.of(context).screenPause,
    showBack: false,
  );
}
