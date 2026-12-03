import 'dart:async';

import 'package:flutter/foundation.dart';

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
import '../../data/models.dart';

/// Debug-only test bench for the native blocking engine (M2): permissions,
/// pick real apps, set a tiny limit or a quiet window that is on right now,
/// start the monitor or a 5-minute focus, and read today's real usage.
///
/// Strings are English on purpose: this screen never ships in release.
class BlockerDebugScreen extends ConsumerStatefulWidget {
  const BlockerDebugScreen({super.key});

  @override
  ConsumerState<BlockerDebugScreen> createState() => _BlockerDebugState();
}

class _BlockerDebugState extends ConsumerState<BlockerDebugScreen> {
  BlockerPermissions? _perms;
  List<AppInfo> _apps = const [];
  final Set<String> _picked = {};
  NativeTodayStats? _stats;
  int _limit = 1;
  bool _quietNow = false;
  bool _strict = false;
  String _log = '';
  PickedCount _iosPicked = const PickedCount(0, 0, 0);

  bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;
  StreamSubscription<BlockerEvent>? _events;
  late final AppLifecycleListener _life;

  BlockerChannel get _ch => ref.read(blockerChannelProvider);

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _refresh);
    _events = _ch.events.listen(
      (e) => _say('event ${e.type} ${e.data}'),
      onError: (_) {},
    );
    _refresh();
  }

  @override
  void dispose() {
    _life.dispose();
    _events?.cancel();
    super.dispose();
  }

  void _say(String s) {
    if (mounted) setState(() => _log = s);
  }

  Future<void> _refresh() async {
    final perms = await _ch.permissions();
    if (_ios) {
      final picked = await _ch.pickedCount();
      if (mounted) {
        setState(() {
          _perms = perms;
          _iosPicked = picked;
        });
      }
      return;
    }
    final apps = perms.usageAccess ? await _ch.launchableApps() : <AppInfo>[];
    final stats = perms.usageAccess ? await _ch.todayStats() : null;
    if (!mounted) return;
    setState(() {
      _perms = perms;
      _apps = apps;
      _stats = stats;
    });
  }

  Rules _rules() {
    final now = TimeOfDay.now();
    final start = now.hour * 60 + now.minute;
    return Rules(
      loudApps: _picked.toList(),
      limits: {for (final p in _picked) p: _limit},
      quietHours: [
        if (_quietNow)
          QuietHoursRule(
            id: 'debug',
            name: 'Debug',
            start: start,
            end: (start + 15) % (24 * 60),
            days: const {1, 2, 3, 4, 5, 6, 7},
            enabled: true,
          ),
      ],
      strict: _strict,
    );
  }

  Future<void> _saveAndStart() async {
    await _ch.saveRules(_rules(), pro: true);
    await _ch.startMonitor();
    _say('Saved ${_picked.length} apps, monitor started');
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (_ios) return _buildIos(context);
    final p = UPalette.of(context);
    final perms = _perms;
    Widget permRow(String title, bool? ok, String which) => ValueRow(
      title: title,
      value: ok == null ? '…' : (ok ? 'on' : 'off'),
      onTap: () => _ch.openSettings(which),
    );
    final labels = {for (final a in _apps) a.package: a.label};
    return Scaffold(
      body: UScreen(
        top: [
          Align(
            alignment: Alignment.centerLeft,
            child: Transform.translate(
              offset: const Offset(-10, 0),
              child: UIconButton(
                icon: UIcons.back,
                label: 'Back',
                onPressed: () => context.pop(),
              ),
            ),
          ),
          const SizedBox(height: USpace.lg),
          const TitleRow(title: 'Blocker test bench'),
          const SizedBox(height: USpace.sm),
          Text(
            'Debug builds only. Pick apps, save, then open one of them.',
            style: UText.body.copyWith(color: p.muted),
          ),
          const SizedBox(height: USpace.xl),
          const SectionLabel('Permissions'),
          const SizedBox(height: USpace.sm),
          HairlineList(
            children: [
              permRow('Usage access', perms?.usageAccess, 'usage'),
              permRow('Display over apps', perms?.overlay, 'overlay'),
              permRow('Notifications', perms?.notifications, 'notifications'),
              permRow(
                'Battery unrestricted',
                perms?.batteryUnrestricted,
                'battery',
              ),
              ValueRow(
                title: 'Monitor service',
                value: perms == null
                    ? '…'
                    : (perms.serviceRunning ? 'running' : 'stopped'),
                onTap: _refresh,
                showChevron: false,
              ),
            ],
          ),
          const SizedBox(height: USpace.section),
          const SectionLabel('Rules'),
          const SizedBox(height: USpace.sm),
          HairlineList(
            children: [
              ValueRow(
                title: 'Daily limit per app',
                value: formatMinutes(_limit),
                onTap: () => setState(
                  () => _limit = switch (_limit) {
                    1 => 2,
                    2 => 5,
                    5 => 15,
                    _ => 1,
                  },
                ),
              ),
              SwitchRow(
                title: 'Quiet hours now',
                subtitle: 'A 15 min window starting now',
                value: _quietNow,
                onChanged: (v) => setState(() => _quietNow = v),
              ),
              SwitchRow(
                title: 'Strict mode',
                subtitle: 'No unlocks in quiet hours',
                value: _strict,
                onChanged: (v) => setState(() => _strict = v),
              ),
            ],
          ),
          const SizedBox(height: USpace.section),
          SectionLabel('Today (real) · ${_stats?.pickups ?? 0} pickups'),
          const SizedBox(height: USpace.sm),
          Text(
            [
              'Loud time ${formatMinutes(_stats?.loudMinutes ?? 0)}',
              'Blocked opens ${_stats?.blockedOpens ?? 0}',
              for (final e in (_stats?.perApp ?? const <String, int>{}).entries)
                '${labels[e.key] ?? e.key}: ${formatMinutes(e.value)}',
            ].join('\n'),
            style: UText.mono12.copyWith(color: p.fg),
          ),
          if (_log.isNotEmpty) ...[
            const SizedBox(height: USpace.sm),
            Text(_log, style: UText.mono12.copyWith(color: UColors.calm)),
          ],
          const SizedBox(height: USpace.section),
          SectionLabel('Loud apps (${_picked.length} picked)'),
          const SizedBox(height: USpace.sm),
          if (_apps.isEmpty)
            Text(
              perms?.usageAccess == false
                  ? 'Turn on usage access to list apps.'
                  : 'No apps found.',
              style: UText.small.copyWith(color: p.muted),
            ),
          HairlineList(
            children: [
              for (final a in _apps.take(40))
                SelectRow(
                  title: a.label,
                  subtitle: '${formatMinutes(a.avgMinutesPerDay)} a day',
                  selected: _picked.contains(a.package),
                  onChanged: (v) => setState(
                    () =>
                        v ? _picked.add(a.package) : _picked.remove(a.package),
                  ),
                ),
            ],
          ),
        ],
        bottom: [
          PrimaryButton(
            label: 'Save rules and start',
            onPressed: _picked.isEmpty ? null : _saveAndStart,
          ),
          SecondaryButton(
            label: 'Start a 5 min focus',
            onPressed: _picked.isEmpty
                ? null
                : () async {
                    await _ch.saveRules(_rules(), pro: true);
                    await _ch.startFocus(
                      minutes: 5,
                      strict: _strict,
                      label: 'Debug focus',
                    );
                    _say('Focus started');
                  },
          ),
          SecondaryButton(
            label: 'Stop monitor',
            onPressed: () async {
              await _ch.stopMonitor();
              _say('Monitor stopped');
              await _refresh();
            },
          ),
        ],
      ),
    );
  }

  /// iOS: Screen Time access, Apple's picker, and a focus shield.
  Widget _buildIos(BuildContext context) {
    final p = UPalette.of(context);
    final ok = _perms?.usageAccess;
    final picked = _iosPicked;
    return Scaffold(
      body: UScreen(
        top: [
          Align(
            alignment: Alignment.centerLeft,
            child: Transform.translate(
              offset: const Offset(-10, 0),
              child: UIconButton(
                icon: UIcons.back,
                label: 'Back',
                onPressed: () => context.pop(),
              ),
            ),
          ),
          const SizedBox(height: USpace.lg),
          const TitleRow(title: 'Blocker test bench'),
          const SizedBox(height: USpace.sm),
          Text(
            'iPhone: allow Screen Time, pick apps, then start a focus.',
            style: UText.body.copyWith(color: p.muted),
          ),
          const SizedBox(height: USpace.xl),
          HairlineList(
            children: [
              ValueRow(
                title: 'Screen Time access',
                value: ok == null ? '…' : (ok ? 'on' : 'off'),
                onTap: () async {
                  final granted = await _ch.requestAuthorization();
                  _say(granted ? 'Access granted' : 'Access not granted');
                  await _refresh();
                },
              ),
              ValueRow(
                title: 'Loud apps',
                value: '${picked.apps} apps · ${picked.categories} categories',
                onTap: () async {
                  final c = await _ch.pickApps();
                  if (mounted) setState(() => _iosPicked = c);
                },
              ),
              SwitchRow(
                title: 'Strict',
                subtitle: 'No way to end early',
                value: _strict,
                onChanged: (v) => setState(() => _strict = v),
              ),
            ],
          ),
          if (_log.isNotEmpty) ...[
            const SizedBox(height: USpace.sm),
            Text(_log, style: UText.mono12.copyWith(color: UColors.calm)),
          ],
        ],
        bottom: [
          PrimaryButton(
            label: 'Start a 5 min focus',
            onPressed: picked.isEmpty
                ? null
                : () async {
                    await _ch.startFocus(
                      minutes: 5,
                      strict: _strict,
                      label: 'Debug focus',
                    );
                    _say('Focus on: picked apps are shielded');
                  },
          ),
          SecondaryButton(
            label: 'End focus',
            onPressed: () async {
              final ok = await _ch.endFocus();
              _say(ok ? 'Focus ended' : 'Strict focus cannot end early');
            },
          ),
        ],
      ),
    );
  }
}
