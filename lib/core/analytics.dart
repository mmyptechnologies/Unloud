import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Product analytics (event list in docs/01-product-spec.md).
/// Never pass app names or package names: usage stays on the phone.
abstract final class Analytics {
  static void log(String name, [Map<String, Object> params = const {}]) {
    if (kDebugMode) debugPrint('analytics: $name $params');
    if (Firebase.apps.isNotEmpty) {
      unawaited(
        FirebaseAnalytics.instance
            .logEvent(name: name, parameters: params)
            .catchError((Object _) {}),
      );
    }
  }
}
