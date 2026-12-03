import 'package:material_ui/material_ui.dart';

import '../../core/ui/placeholder_screen.dart';
import '../../l10n/app_localizations.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) => PlaceholderScreen(
    title: AppLocalizations.of(context).screenInsights,
    showBack: false,
  );
}
