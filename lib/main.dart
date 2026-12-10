import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/onboarding_state.dart';
import 'data/device.dart';
import 'data/providers.dart';

// Retain the shield engine entrypoint in AOT release builds.
export 'shield_main.dart' show shieldMain;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
  // goes here once `flutterfire configure` has generated firebase_options.dart.
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      deviceDataProvider.overrideWithValue(true),
      prefsProvider.overrideWithValue(prefs),
    ],
  );
  // Returning users: make sure the engine has the saved rules and runs.
  if (container.read(onboardingDoneProvider)) {
    await container.read(rulesProvider.notifier).syncAndStart();
  }
  runApp(
    UncontrolledProviderScope(container: container, child: const UnloudApp()),
  );
}
