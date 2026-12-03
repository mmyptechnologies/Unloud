import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// True in the real app: data comes from the phone and the native engine.
/// False (the default) in tests, previews and the design gallery's fake mode.
final deviceDataProvider = Provider<bool>((_) => false);

/// Loaded once in main(). Null in tests: nothing is saved.
final prefsProvider = Provider<SharedPreferences?>((_) => null);

/// Overridable so tests can render the iPhone variants.
final platformProvider = Provider<TargetPlatform>((_) => defaultTargetPlatform);

final isIosProvider = Provider<bool>(
  (ref) => ref.watch(platformProvider) == TargetPlatform.iOS,
);

/// SharedPreferences keys. Usage data and rules never leave the phone.
abstract final class PrefKeys {
  static const onboardingDone = 'onboarding_done';
  static const rules = 'rules_json';
  static const appLabels = 'app_labels';
  static const installedOn = 'installed_on';
}
