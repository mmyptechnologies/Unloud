import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/platform/blocker_channel.dart';
import '../../core/platform/blocker_provider.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../data/device.dart';
import '../../l10n/app_localizations.dart';
import 'onboarding_header.dart';

enum PermissionKind { usage, overlay, notifications, screenTime }

/// Prominent disclosure shown before each special permission (Play policy).
/// Opens the system setting, re-checks the grant when the user comes back,
/// and moves on. A denial explains what won't work; it never loops.
class PermissionScreen extends ConsumerStatefulWidget {
  const PermissionScreen({
    super.key,
    required this.kind,
    required this.next,
    this.onDone,
  });

  final PermissionKind kind;
  final String next;

  /// Runs instead of pushing [next] (the last onboarding step on iPhone).
  final void Function(BuildContext context)? onDone;

  @override
  ConsumerState<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends ConsumerState<PermissionScreen> {
  late final AppLifecycleListener _life;
  bool _waiting = false;
  bool _denied = false;

  BlockerChannel get _ch => ref.read(blockerChannelProvider);
  bool get _device => ref.read(deviceDataProvider);

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _onResume);
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  bool _granted(BlockerPermissions p) => switch (widget.kind) {
    PermissionKind.usage => p.usageAccess,
    PermissionKind.overlay => p.overlay,
    PermissionKind.notifications => p.notifications,
    PermissionKind.screenTime => p.usageAccess,
  };

  void _next() {
    if (!mounted) return;
    final done = widget.onDone;
    done != null ? done(context) : context.push(widget.next);
  }

  Future<void> _onResume() async {
    if (!_waiting) return;
    _waiting = false;
    final ok = _granted(await _ch.permissions());
    if (ok) {
      _next();
    } else if (mounted) {
      setState(() => _denied = true);
    }
  }

  Future<void> _ask() async {
    if (!_device) return _next();
    if (_granted(await _ch.permissions())) return _next();
    if (widget.kind == PermissionKind.screenTime) {
      final ok = await _ch.requestAuthorization();
      ok ? _next() : setState(() => _denied = true);
      return;
    }
    _waiting = true;
    await _ch.openSettings(switch (widget.kind) {
      PermissionKind.usage => 'usage',
      PermissionKind.overlay => 'overlay',
      _ => 'notifications',
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, body, denied, icon) = switch (widget.kind) {
      PermissionKind.usage => (
        l10n.permUsageTitle,
        l10n.permUsageBody,
        l10n.permDeniedUsage,
        UIcons.timer,
      ),
      PermissionKind.overlay => (
        l10n.permOverlayTitle,
        l10n.permOverlayBody,
        l10n.permDeniedOverlay,
        UIcons.block,
      ),
      PermissionKind.notifications => (
        l10n.permNotificationsTitle,
        l10n.permNotificationsBody,
        l10n.permDeniedNotifications,
        UIcons.moon,
      ),
      PermissionKind.screenTime => (
        l10n.permScreenTimeTitle,
        l10n.permScreenTimeBody,
        l10n.permDeniedScreenTime,
        UIcons.timer,
      ),
    };
    final first =
        widget.kind == PermissionKind.usage ||
        widget.kind == PermissionKind.screenTime;
    return Scaffold(
      body: UScreen(
        top: [
          OnboardingHeader(step: first ? 1 : 2),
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
          if (_denied) ...[
            const SizedBox(height: USpace.lg),
            Semantics(
              liveRegion: true,
              child: Text(
                denied,
                style: UText.body.copyWith(color: UColors.loud),
              ),
            ),
          ],
        ],
        bottom: [
          PrimaryButton(
            label: widget.kind == PermissionKind.screenTime
                ? l10n.permAllow
                : l10n.permContinue,
            onPressed: _ask,
          ),
          SecondaryButton(label: l10n.notNow, onPressed: _next),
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
