import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'core/theme/unloud_theme.dart';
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
  const ShieldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: unloudQuietTheme(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const PauseScreen(),
    );
  }
}
