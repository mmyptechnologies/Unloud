import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/placeholder_screen.dart';
import '../../l10n/app_localizations.dart';

class FocusSetupScreen extends StatelessWidget {
  const FocusSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlaceholderScreen(
      title: l10n.screenFocusSetup,
      actions: [
        FilledButton(
          onPressed: () => context.pushReplacement(Routes.focusRunning),
          child: Text(l10n.continueLabel),
        ),
      ],
    );
  }
}

/// Quiet mode = dark.
class FocusRunningScreen extends StatelessWidget {
  const FocusRunningScreen({super.key});

  @override
  Widget build(BuildContext context) => Theme(
    data: unloudQuietTheme(),
    child: PlaceholderScreen(
      title: AppLocalizations.of(context).screenFocusRunning,
    ),
  );
}
