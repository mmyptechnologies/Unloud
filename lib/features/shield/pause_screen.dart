import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/choice_widgets.dart';
import '../../core/ui/rings.dart';
import '../../core/ui/rows.dart';
import '../../core/ui/screen.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

/// Screen 04: shown over a blocked app. Always dark. Runs in the shield
/// engine (lib/shield_main.dart); M2/M4 feed it from `shieldContext`.
class PauseScreen extends StatefulWidget {
  const PauseScreen({
    super.key,
    required this.shield,
    required this.onClose,
    required this.onUnlock,
  });

  final ShieldContext shield;
  final VoidCallback onClose;
  final void Function(int minutes) onUnlock;

  @override
  State<PauseScreen> createState() => _PauseScreenState();
}

class _PauseScreenState extends State<PauseScreen> {
  static const _options = [5, 10, 15, 30];
  int _minutes = 5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = widget.shield;
    final strictBlocks = s.strict && s.reason != BlockReason.limit;
    final canUnlock = !strictBlocks && s.unlocksLeft > 0;
    final (reason, title, body) = switch (s.reason) {
      BlockReason.limit => (
        l10n.reasonLimit,
        l10n.pauseTitleLimit(s.label),
        l10n.pauseBodyLimit(s.usedMin, s.limitMin),
      ),
      BlockReason.quietHours => (
        l10n.reasonQuietHours,
        l10n.pauseTitleQuiet(
          s.label,
          formatClock(s.until.hour * 60 + s.until.minute),
        ),
        l10n.pauseBodyQuiet,
      ),
      BlockReason.focus => (
        l10n.reasonFocus,
        l10n.pauseTitleFocus(
          s.until.difference(DateTime.now()).inMinutes.clamp(1, 999),
        ),
        l10n.pauseBodyFocus,
      ),
    };

    return Theme(
      data: unloudQuietTheme(),
      child: Scaffold(
        backgroundColor: UColors.darkBg,
        body: UScreen(
          bottomGap: 10,
          top: [
            SizedBox(
              height: 32,
              child: Row(
                children: [
                  AppCircle(label: s.label, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.label,
                      overflow: TextOverflow.ellipsis,
                      style: UText.bodyMedium.copyWith(color: UColors.darkText),
                    ),
                  ),
                  Text(
                    reason.toUpperCase(),
                    style: UText.label.copyWith(color: UColors.darkMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Semantics(
              header: true,
              child: Text(
                title,
                style: UText.headline.copyWith(color: UColors.darkText),
              ),
            ),
            const SizedBox(height: 10),
            Text(body, style: UText.body.copyWith(color: UColors.darkMuted)),
            const SizedBox(height: 32),
            Center(
              child: BreathCircle(
                inhaleLabel: l10n.breatheIn,
                exhaleLabel: l10n.breatheOut,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.breathCaption,
              textAlign: TextAlign.center,
              style: UText.caption.copyWith(color: UColors.darkMuted),
            ),
          ],
          bottom: [
            PrimaryButton(
              label: l10n.closeApp(s.label),
              onPressed: widget.onClose,
            ),
            if (canUnlock) ...[
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  l10n.openAnywayFor,
                  style: UText.small.copyWith(color: UColors.darkMuted),
                ),
              ),
              ChipGroup(
                children: [
                  for (final m in _options)
                    ChipToggle(
                      label: l10n.minuteChip(m),
                      semanticLabel: l10n.minutesShort(m),
                      selected: m == _minutes,
                      onTap: () => setState(() => _minutes = m),
                    ),
                ],
              ),
              HoldButton(
                label: l10n.holdToOpen(_minutes),
                semanticAction: l10n.holdToOpenAction(s.label, _minutes),
                onCompleted: () => widget.onUnlock(_minutes),
              ),
              Text(
                l10n.unlocksLeft(s.unlocksLeft, s.maxUnlocks),
                textAlign: TextAlign.center,
                style: UText.mono12.copyWith(color: UColors.darkMuted),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.only(top: USpace.sm),
                child: Text(
                  strictBlocks ? l10n.strictIsOn : l10n.noUnlocksLeft,
                  textAlign: TextAlign.center,
                  style: UText.mono12.copyWith(color: UColors.darkMuted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
