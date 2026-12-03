import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'core/platform/blocker_channel.dart';
import 'core/theme/unloud_theme.dart';
import 'data/fake_data.dart';
import 'data/models.dart';
import 'features/shield/pause_screen.dart';
import 'l10n/app_localizations.dart';

/// Second Dart entrypoint, run by the cached "shield" FlutterEngine that
/// ShieldActivity uses (docs/03-architecture.md, "Two Flutter engines").
/// Keep it light: no Firebase, no heavy services.
@pragma('vm:entry-point')
void shieldMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ShieldApp(channel: BlockerChannel()));
}

class ShieldApp extends StatefulWidget {
  const ShieldApp({super.key, this.shield, this.channel});

  /// Fixed context for tests and previews. When null, it is read from
  /// [channel] every time the shield comes to the front.
  final ShieldContext? shield;
  final BlockerChannel? channel;

  @override
  State<ShieldApp> createState() => _ShieldAppState();
}

class _ShieldAppState extends State<ShieldApp> {
  ShieldContext? _shield;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _shield = widget.shield;
    // The engine is cached and outlives the activity: refresh on each show.
    _life = AppLifecycleListener(onResume: _load);
    // The native side also asks for a reload each time it shows the pause
    // screen (as an activity or, on some phones, as an overlay window).
    if (widget.channel != null) {
      _shieldChannel.setMethodCallHandler((call) async {
        if (call.method == 'refresh') await _load();
      });
    }
    _load();
  }

  Future<void> _load() async {
    final ch = widget.channel;
    if (widget.shield != null || ch == null) return;
    final s = await ch.shieldContext();
    if (!mounted) return;
    if (s == null) {
      // Nothing is blocked any more (Go quiet ended, quiet hours over): close
      // instead of leaving an empty dark screen over the app.
      if (_shield != null) setState(() => _shield = null);
      await ch.dismissShield();
      return;
    }
    setState(() => _shield = s);
  }

  static const _shieldChannel = MethodChannel('app.unloud/shield');

  @override
  void dispose() {
    _shieldChannel.setMethodCallHandler(null);
    _life.dispose();
    super.dispose();
  }

  Future<void> _close() async => widget.channel?.goHome();

  Future<void> _unlock(int minutes) async {
    final ch = widget.channel;
    if (ch == null) return;
    final left = await ch.grantUnlock(minutes, package: _shield?.package);
    // Refused (strict, or none left): show the latest state instead.
    if (left == null) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final shield =
        _shield ??
        (kDebugMode && widget.channel == null
            ? FakeData.shield(BlockReason.limit, DateTime.now())
            : null);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: unloudQuietTheme(),
      onGenerateTitle: (c) => AppLocalizations.of(c).appName,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: shield == null
          ? const _Blank()
          : PauseScreen(
              key: ValueKey('${shield.package}/${shield.reason}'),
              shield: shield,
              onClose: _close,
              onUnlock: _unlock,
            ),
    );
  }
}

class _Blank extends StatelessWidget {
  const _Blank();

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: UPalette.of(context).bg);
}
