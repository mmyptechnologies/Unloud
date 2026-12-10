import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

enum BillingPlan { yearly, monthly }

/// Store product IDs configured in Google Play Console and App Store Connect.
abstract final class BillingIds {
  static const yearly = 'unloud_pro_yearly';
  static const monthly = 'unloud_pro_monthly';
  static const all = {yearly, monthly};

  static BillingPlan planFor(String productId) =>
      productId.contains('month') ? BillingPlan.monthly : BillingPlan.yearly;
}

@immutable
class StoreProductInfo {
  const StoreProductInfo({
    required this.id,
    required this.plan,
    required this.price,
    required this.currencyCode,
    this.rawProduct,
  });

  final String id;
  final BillingPlan plan;
  final String price;
  final String currencyCode;
  final ProductDetails? rawProduct;
}

abstract class BillingBackend {
  Future<List<StoreProductInfo>> loadProducts();
  Future<void> buy(StoreProductInfo product);
  Future<void> restore();
  void dispose();
}

class StubBillingBackend implements BillingBackend {
  @override
  Future<List<StoreProductInfo>> loadProducts() async => const [];

  @override
  Future<void> buy(StoreProductInfo product) async {}

  @override
  Future<void> restore() async {}

  @override
  void dispose() {}
}

class StoreBillingBackend implements BillingBackend {
  StoreBillingBackend({
    InAppPurchase? iap,
    FirebaseFunctions? functions,
    void Function(String message)? onError,
  })  : _iap = iap ?? InAppPurchase.instance,
        _functions =
            functions ?? FirebaseFunctions.instanceFor(region: 'asia-south1'),
        _onError = onError {
    _sub = _iap.purchaseStream.listen(
      _onPurchases,
      onError: (Object e) => _onError?.call(e.toString()),
    );
  }

  final InAppPurchase _iap;
  final FirebaseFunctions _functions;
  final void Function(String message)? _onError;
  late final StreamSubscription<List<PurchaseDetails>> _sub;

  @override
  Future<List<StoreProductInfo>> loadProducts() async {
    final available = await _iap.isAvailable();
    if (!available) return const [];
    final resp = await _iap.queryProductDetails(BillingIds.all);
    return resp.productDetails
        .map(
          (p) => StoreProductInfo(
            id: p.id,
            plan: BillingIds.planFor(p.id),
            price: p.price,
            currencyCode: p.currencyCode,
            rawProduct: p,
          ),
        )
        .toList();
  }

  @override
  Future<void> buy(StoreProductInfo product) async {
    final raw = product.rawProduct;
    if (raw == null) return;
    await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: raw),
    );
  }

  @override
  Future<void> restore() => _iap.restorePurchases();

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      if (p.status == PurchaseStatus.error) {
        _onError?.call(p.error?.message ?? 'Purchase failed');
      } else if (p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored) {
        await _verifyOnServer(p);
      }
      if (p.pendingCompletePurchase) {
        await _iap.completePurchase(p);
      }
    }
  }

  Future<void> _verifyOnServer(PurchaseDetails p) async {
    final token = p.verificationData.serverVerificationData;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _functions.httpsCallable('verifyApplePurchase').call<void>({
        'receiptData': token,
        'productId': p.productID,
      });
    } else {
      await _functions.httpsCallable('verifyPlayPurchase').call<void>({
        'purchaseToken': token,
        'productId': p.productID,
      });
    }
  }

  @override
  void dispose() {
    unawaited(_sub.cancel());
  }
}

final billingBackendProvider = Provider<BillingBackend>((ref) {
  if (Firebase.apps.isEmpty) return StubBillingBackend();
  final backend = StoreBillingBackend();
  ref.onDispose(backend.dispose);
  return backend;
});
