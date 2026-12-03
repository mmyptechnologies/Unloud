import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ui/placeholder_screen.dart';
import '../../l10n/app_localizations.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlaceholderScreen(
      title: l10n.screenRules,
      showBack: false,
      actions: [
        OutlinedButton(
          onPressed: () => context.push('/rules/quiet/bed'),
          child: Text(l10n.screenEditQuietHours),
        ),
        OutlinedButton(
          onPressed: () => context.push('/rules/limit/com.instagram.android'),
          child: Text(l10n.screenEditLimit),
        ),
      ],
    );
  }
}

class EditQuietHoursScreen extends StatelessWidget {
  const EditQuietHoursScreen({super.key, required this.ruleId});
  final String ruleId;

  @override
  Widget build(BuildContext context) => PlaceholderScreen(
    title: AppLocalizations.of(context).screenEditQuietHours,
  );
}

class EditLimitScreen extends StatelessWidget {
  const EditLimitScreen({super.key, required this.packageName});
  final String packageName;

  @override
  Widget build(BuildContext context) =>
      PlaceholderScreen(title: AppLocalizations.of(context).screenEditLimit);
}
