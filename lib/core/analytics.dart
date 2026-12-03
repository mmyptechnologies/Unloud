import 'package:flutter/foundation.dart';

/// Product analytics (event list in docs/01-product-spec.md). A stub until
/// Firebase is configured in M6, then backed by firebase_analytics.
/// Never pass app names or package names: usage stays on the phone.
abstract final class Analytics {
  static void log(String name, [Map<String, Object> params = const {}]) {
    if (kDebugMode) debugPrint('analytics: $name $params');
  }
}
