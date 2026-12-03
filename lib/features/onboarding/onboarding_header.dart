import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/unloud_theme.dart';
import '../../core/ui/u_icon.dart';
import '../../l10n/app_localizations.dart';

/// Back button + three progress bars (permissions, apps, plan).
class OnboardingHeader extends StatelessWidget {
  const OnboardingHeader({super.key, required this.step});

  /// 1..3
  final int step;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Transform.translate(
            offset: const Offset(-10, 0),
            child: UIconButton(
              icon: UIcons.back,
              label: l10n.backLabel,
              onPressed: () => context.canPop()
                  ? context.pop()
                  : Navigator.maybePop(context),
            ),
          ),
          const Spacer(),
          Semantics(
            label: l10n.stepOf(step, 3),
            child: Row(
              children: [
                for (var i = 1; i <= 3; i++) ...[
                  if (i > 1) const SizedBox(width: 6),
                  Container(
                    width: 22,
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= step ? UColors.ink : UColors.hairline,
                      borderRadius: BorderRadius.circular(URadius.bar),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
