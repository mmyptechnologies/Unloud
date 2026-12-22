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
    this.status,
    this.expiresAt,
  });

  factory EntitlementState.fromUserDoc(
    Map<String, dynamic>? data, {
    DateTime? now,
  }) {
    if (data == null) return const EntitlementState(pro: false);
    final rawPro = data['pro'];
    if (rawPro is bool) {
      return EntitlementState(
        pro: rawPro,
        trialUsed: data['trialUsed'] as bool? ?? false,
      );
    }
    if (rawPro is! Map<String, dynamic>) {
      return EntitlementState(
        pro: false,
        trialUsed: data['trialUsed'] as bool? ?? false,
      );
    }
    final ts = rawPro['currentPeriodEnd'];
    final expiresAt = ts is Timestamp ? ts.toDate() : null;
    final clock = now ?? DateTime.now();
    final active = (rawPro['active'] as bool? ?? false) &&
        (expiresAt == null || expiresAt.isAfter(clock));
    return EntitlementState(
      pro: active,
      trialUsed: data['trialUsed'] as bool? ?? false,
      source: rawPro['source'] as String?,
      plan: rawPro['plan'] as String?,
      status: rawPro['status'] as String?,
      expiresAt: expiresAt,
    );
  }

  final bool pro;
  final bool trialUsed;
  final String? source;
  final String? plan;
  final String? status;
  final DateTime? expiresAt;

  bool get isTrialEligible => !trialUsed && !pro;

  String get statusLabel => switch (status) {
        'trial' => 'Free trial',
        'active' => 'Active',
        'grace' => 'Grace period',
        'cancelled' => 'Cancels at period end',
        'halted' => 'Payment issue',
        'expired' => 'Expired',
        _ => pro ? 'Active' : 'Free',
      };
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
      .map((snap) => EntitlementState.fromUserDoc(snap.data()));
});
