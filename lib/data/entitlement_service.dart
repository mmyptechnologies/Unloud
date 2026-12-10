import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_service.dart';
import 'device.dart';

@immutable
class EntitlementState {
  const EntitlementState({
    required this.pro,
    this.trialUsed = false,
    this.source,
    this.plan,
    this.expiresAt,
  });

  final bool pro;
  final bool trialUsed;
  final String? source;
  final String? plan;
  final DateTime? expiresAt;
}

final entitlementProvider = StreamProvider<EntitlementState>((ref) {
  if (!ref.watch(deviceDataProvider) || Firebase.apps.isEmpty) {
    return Stream.value(const EntitlementState(pro: true));
  }
  final user = ref.watch(authUserProvider).value;
  if (user == null) {
    return Stream.value(const EntitlementState(pro: false));
  }
  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .snapshots()
      .map((snap) {
    final data = snap.data();
    if (data == null) return const EntitlementState(pro: false);
    final ts = data['proExpiresAt'];
    final expiresAt = ts is Timestamp ? ts.toDate() : null;
    final active = (data['pro'] as bool? ?? false) &&
        (expiresAt == null || expiresAt.isAfter(DateTime.now()));
    return EntitlementState(
      pro: active,
      trialUsed: data['trialUsed'] as bool? ?? false,
      source: data['proSource'] as String?,
      plan: data['proPlan'] as String?,
      expiresAt: expiresAt,
    );
  });
});
