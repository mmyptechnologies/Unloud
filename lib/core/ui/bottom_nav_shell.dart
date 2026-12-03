import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/unloud_theme.dart';

/// Wraps Today / Rules / Insights with the 3-tab bottom nav.
/// M1 replaces the Material NavigationBar with the custom `BottomNav` widget.
class BottomNavShell extends StatelessWidget {
  const BottomNavShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        height: 72,
        backgroundColor: UColors.paper,
        indicatorColor: Colors.transparent,
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.circle_outlined),
            label: l10n.navToday,
          ),
          NavigationDestination(
            icon: const Icon(Icons.tune),
            label: l10n.navRules,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart),
            label: l10n.navInsights,
          ),
        ],
      ),
    );
  }
}
