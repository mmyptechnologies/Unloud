import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/onboarding_state.dart';
import 'data/auth_service.dart';
import 'data/device.dart';
import 'data/providers.dart';
import 'firebase_options.dart';

// Retain the shield engine entrypoint in AOT release builds.
export 'shield_main.dart' show shieldMain;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      deviceDataProvider.overrideWithValue(true),
      prefsProvider.overrideWithValue(prefs),
    ],
  );
  unawaited(
    container.read(authBackendProvider).ensureSignedIn().catchError((Object _) {
      return null;
    }),
  );
  bindBlockingEntitlement(container);
  // Returning users: make sure the engine has the saved rules and runs.
  if (container.read(onboardingDoneProvider)) {
    await container.read(rulesProvider.notifier).syncAndStart();
  }
  runApp(
    UncontrolledProviderScope(container: container, child: const UnloudApp()),
  );
}
