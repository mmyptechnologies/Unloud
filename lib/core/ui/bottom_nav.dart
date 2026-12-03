import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/unloud_theme.dart';
import 'u_icon.dart';

/// 72 px nav with a top hairline and three items.
class BottomNav extends StatelessWidget {
  const BottomNav({super.key, required this.index, required this.onTap});

  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = [
      (UIcons.today, l10n.navToday),
      (UIcons.rules, l10n.navRules),
      (UIcons.insights, l10n.navInsights),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: UColors.paper,
        border: Border(top: BorderSide(color: UColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: USize.navBar,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              USpace.screenX,
              USpace.sm,
              USpace.screenX,
              USpace.md,
            ),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: Semantics(
                      selected: i == index,
                      button: true,
                      label: items[i].$2,
                      excludeSemantics: true,
                      child: InkResponse(
                        onTap: () => onTap(i),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            UIcon(
                              items[i].$1,
                              color: i == index ? UColors.ink : UColors.muted,
                            ),
                            const SizedBox(height: USpace.xs),
                            Text(
                              items[i].$2,
                              maxLines: 1,
                              style: (i == index ? UText.navActive : UText.nav)
                                  .copyWith(
                                    color: i == index
                                        ? UColors.ink
                                        : UColors.muted,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Wraps Today / Rules / Insights with [BottomNav].
class BottomNavShell extends StatelessWidget {
  const BottomNavShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: BottomNav(
        index: shell.currentIndex,
        onTap: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
      ),
    );
  }
}
