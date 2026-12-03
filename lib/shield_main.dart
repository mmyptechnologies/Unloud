import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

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
  runApp(const ShieldApp());
}

class ShieldApp extends StatelessWidget {
  const ShieldApp({super.key, this.shield});

  /// From the `shieldContext` channel call in M2; fake until then.
  final ShieldContext? shield;

  @override
  Widget build(BuildContext context) {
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
      home: PauseScreen(
        shield: shield ?? FakeData.shield(BlockReason.limit, DateTime.now()),
        // M2: goHome / grantUnlock over the blocker channel.
        onClose: SystemNavigator.pop,
        onUnlock: (_) => SystemNavigator.pop(),
      ),
    );
  }
}
