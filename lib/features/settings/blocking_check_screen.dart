import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/platform/blocker_channel.dart';
import '../../core/platform/blocker_provider.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/rows.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';

/// Settings › Blocking check: what the engine sees, so a person (or
/// support) can tell why an app wasn't paused.
class BlockingCheckScreen extends ConsumerStatefulWidget {
  const BlockingCheckScreen({super.key});

  @override
  ConsumerState<BlockingCheckScreen> createState() => _BlockingCheckState();
}

class _BlockingCheckState extends ConsumerState<BlockingCheckScreen> {
  late final AppLifecycleListener _life;
  BlockerPermissions? _perms;
  BlockerDiagnostics? _diag;

  BlockerChannel get _ch => ref.read(blockerChannelProvider);

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _load);
    _load();
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await _ch.permissions();
    final d = await _ch.diagnostics();
    if (mounted) {
      setState(() {
        _perms = p;
        _diag = d;
      });
    }
  }

  String _time(DateTime t) => formatClock(t.hour * 60 + t.minute);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = _perms;
    final d = _diag;
    String onOff(bool? v) =>
        v == null ? '…' : (v ? l10n.checkOn : l10n.checkOff);
    final lastApp = d?.lastSeenPackage;
    final lastBlock = d?.lastBlockAt;
    final blockText = lastBlock == null
        ? l10n.checkNever
        : switch (d?.lastShownVia) {
            'overlay' => l10n.checkShownOverlay(_time(lastBlock)),
            'failed' => l10n.checkShownFailed(_time(lastBlock)),
            _ => l10n.checkShownActivity(_time(lastBlock)),
          };
    final rules = ref.watch(rulesProvider);

    return Scaffold(
      body: UScreen(
        top: [
          Align(
            alignment: Alignment.centerLeft,
            child: Transform.translate(
              offset: const Offset(-10, 0),
              child: UIconButton(
                icon: UIcons.back,
                label: l10n.backLabel,
                onPressed: () => context.pop(),
              ),
            ),
          ),
          const SizedBox(height: USpace.lg),
          TitleRow(title: l10n.blockingCheck),
          const SizedBox(height: USpace.sm),
          Text(
            l10n.blockingCheckBody,
            style: UText.body.copyWith(color: UColors.muted),
          ),
          const SizedBox(height: USpace.xl),
          HairlineList(
            children: [
              ValueRow(
                title: l10n.checkUsage,
                value: onOff(p?.usageAccess),
                onTap: () => _ch.openSettings('usage'),
              ),
              ValueRow(
                title: l10n.checkOverlay,
                value: onOff(p?.overlay),
                onTap: () => _ch.openSettings('overlay'),
              ),
              ValueRow(
                title: l10n.checkBattery,
                value: onOff(p?.batteryUnrestricted),
                onTap: () => _ch.openSettings('battery'),
              ),
              ValueRow(
                title: l10n.checkService,
                value: onOff(d?.serviceRunning),
                onTap: null,
                showChevron: false,
              ),
              ValueRow(
                title: l10n.checkLoudApps,
                value: '${rules.loudApps.length}',
                onTap: null,
                showChevron: false,
              ),
              ValueRow(
                title: l10n.checkLastApp,
                value: lastApp == null
                    ? l10n.checkNever
                    : ref.watch(appLabelProvider(lastApp)),
                onTap: null,
                showChevron: false,
              ),
              ValueRow(
                title: l10n.checkLastBlock,
                value: blockText,
                onTap: null,
                showChevron: false,
              ),
            ],
          ),
          if (d?.lastError case final e?) ...[
            const SizedBox(height: USpace.md),
            SelectableText(
              e,
              style: UText.mono12.copyWith(color: UColors.loud),
            ),
          ],
        ],
        bottom: [
          if (d != null && !d.serviceRunning)
            PrimaryButton(
              label: l10n.checkStart,
              onPressed: () async {
                await ref.read(rulesProvider.notifier).syncAndStart();
                await Future<void>.delayed(const Duration(milliseconds: 500));
                await _load();
              },
            ),
          SecondaryButton(label: l10n.checkRefresh, onPressed: _load),
        ],
      ),
    );
  }
}
