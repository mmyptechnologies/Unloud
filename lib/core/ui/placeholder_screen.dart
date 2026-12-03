import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/unloud_theme.dart';

/// Temporary screen used until a milestone builds the real one.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.title,
    this.actions = const [],
    this.showBack = true,
  });

  final String title;
  final List<Widget> actions;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            USpace.screenX,
            USpace.lg,
            USpace.screenX,
            USpace.section,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: USpace.minTouch,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: showBack && canPop
                      ? IconButton(
                          tooltip: l10n.backLabel,
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: USpace.xxl),
              Text(title, style: theme.textTheme.headlineMedium),
              const SizedBox(height: USpace.md),
              Text(l10n.comingSoon, style: theme.textTheme.bodyMedium),
              const Spacer(),
              for (final a in actions) ...[
                a,
                const SizedBox(height: USpace.md),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
