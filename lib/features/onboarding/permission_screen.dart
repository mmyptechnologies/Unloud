import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../l10n/app_localizations.dart';
import 'onboarding_header.dart';

enum PermissionKind { usage, overlay, notifications }

/// Prominent disclosure shown before each special permission (Play policy).
/// M3 opens the system settings and re-checks the grant on resume.
class PermissionScreen extends StatelessWidget {
  const PermissionScreen({super.key, required this.kind, required this.next});

  final PermissionKind kind;
  final String next;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, body, icon) = switch (kind) {
      PermissionKind.usage => (
        l10n.permUsageTitle,
        l10n.permUsageBody,
        UIcons.timer,
      ),
      PermissionKind.overlay => (
        l10n.permOverlayTitle,
        l10n.permOverlayBody,
        UIcons.block,
      ),
      PermissionKind.notifications => (
        l10n.permNotificationsTitle,
        l10n.permNotificationsBody,
        UIcons.moon,
      ),
    };
    return Scaffold(
      body: UScreen(
        top: [
          OnboardingHeader(step: kind == PermissionKind.usage ? 1 : 2),
          const SizedBox(height: USpace.xxl),
          UIcon(icon, size: 32, color: UColors.calm),
          const SizedBox(height: USpace.xl),
          Semantics(
            header: true,
            child: Text(
              title,
              style: UText.headline.copyWith(color: UColors.ink),
            ),
          ),
          const SizedBox(height: 10),
          Text(body, style: UText.body.copyWith(color: UColors.muted)),
          const SizedBox(height: USpace.md),
          Text(
            l10n.permStaysOnPhone,
            style: UText.body.copyWith(color: UColors.muted),
          ),
        ],
        bottom: [
          PrimaryButton(
            label: l10n.permContinue,
            onPressed: () => context.push(next),
          ),
          SecondaryButton(
            label: l10n.notNow,
            onPressed: () => context.push(next),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const UIcon(UIcons.lock, size: 14, color: UColors.muted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  l10n.privacyLine,
                  style: UText.small.copyWith(color: UColors.muted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
