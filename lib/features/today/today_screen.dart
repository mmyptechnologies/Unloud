import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/ui/placeholder_screen.dart';
import '../../l10n/app_localizations.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Stack(
      children: [
        PlaceholderScreen(
          title: l10n.screenToday,
          showBack: false,
          actions: [
            FilledButton(
              onPressed: () => context.push(Routes.focusSetup),
              child: Text(l10n.screenFocusSetup),
            ),
          ],
        ),
        Positioned(
          top: 0,
          right: 8,
          child: SafeArea(
            child: IconButton(
              tooltip: l10n.settingsTooltip,
              onPressed: () => context.push(Routes.settings),
              icon: const Icon(Icons.settings_outlined),
            ),
          ),
        ),
      ],
    );
  }
}
