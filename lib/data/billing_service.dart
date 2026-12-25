import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';

import 'auth_service.dart';

// StoreKit 2 supplies a signed transaction. Our Apple function expects the
// base64 app receipt used by verifyReceipt, including for restored purchases.
Future<String> appleReceiptForVerification(
  String data,
  Future<String?> Function() refresh,
) async {
  if (data.isNotEmpty && !data.contains('.')) return data;
  final receipt = await refresh();
  if (receipt == null || receipt.isEmpty || receipt.contains('.')) {
    throw StateError('App Store receipt unavailable');
  }
  return receipt;
}

enum BillingPlan { yearly, monthly, promo99 }

/// Store product IDs configured in Google Play Console and App Store Connect.
abstract final class BillingIds {
  static const yearly = 'unloud_pro_yearly';
  static const monthly = 'unloud_pro_monthly';
  static const promo99 = 'unloud_pro_promo_99';
  static const all = {yearly, monthly, promo99};

  static BillingPlan planFor(String productId) {
    if (productId == promo99 || productId.contains('promo')) {
      return BillingPlan.promo99;
    }
    return productId.contains('month')
        ? BillingPlan.monthly
        : BillingPlan.yearly;
  }

  static String idFor(BillingPlan plan) => switch (plan) {
        BillingPlan.yearly => yearly,
        BillingPlan.monthly => monthly,
        BillingPlan.promo99 => promo99,
      };
}

/// Location-aware INR (`IN`) / USD (international) pricing helper.
/// Always prefers actual store-returned [StoreProductInfo] prices at checkout.
@immutable
class LocalizedPricing {
  const LocalizedPricing({
    required this.isIndia,
    required this.currencyCode,
    required this.symbol,
    required this.yearlyDisplay,
    required this.monthlyDisplay,
    required this.dailyFramingDisplay,
    required this.promoMonthlyDisplay,
    required this.promoDailyDisplay,
  });

  factory LocalizedPricing.forCountry({
    String? countryCode,
    StoreProductInfo? yearlyProduct,
    StoreProductInfo? monthlyProduct,
    StoreProductInfo? promoProduct,
  }) {
    final cc = (countryCode ??
            PlatformDispatcher.instance.locale.countryCode ??
            'US')
        .toUpperCase();
    final isIndia = cc == 'IN' ||
        yearlyProduct?.currencyCode == 'INR' ||
        monthlyProduct?.currencyCode == 'INR' ||
        promoProduct?.currencyCode == 'INR';

    if (isIndia) {
      return LocalizedPricing(
        isIndia: true,
        currencyCode: 'INR',
        symbol: '₹',
        yearlyDisplay: yearlyProduct?.price ?? '₹1,999',
        monthlyDisplay: monthlyProduct?.price ?? '₹249',
        dailyFramingDisplay: '₹15/day',
        promoMonthlyDisplay: promoProduct?.price ?? '₹99',
        promoDailyDisplay: '₹3.30/day',
      );
    }
    return LocalizedPricing(
      isIndia: false,
      currencyCode: 'USD',
      symbol: r'$',
      yearlyDisplay: yearlyProduct?.price ?? r'$29.99',
      monthlyDisplay: monthlyProduct?.price ?? r'$4.99',
      dailyFramingDisplay: r'$0.49/day',
      promoMonthlyDisplay: promoProduct?.price ?? r'$1.99',
      promoDailyDisplay: r'$0.07/day',
    );
  }

  final bool isIndia;
  final String currencyCode;
  final String symbol;
  final String yearlyDisplay;
  final String monthlyDisplay;
  final String dailyFramingDisplay;
  final String promoMonthlyDisplay;
  final String promoDailyDisplay;
}

@immutable
class StoreProductInfo {
  const StoreProductInfo({
    required this.id,
    required this.plan,
    required this.price,
    required this.currencyCode,
    this.rawPrice,
    this.rawProduct,
  });

  final String id;
  final BillingPlan plan;
  final String price;
  final String currencyCode;
  final double? rawPrice;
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
    required this.auth,
    InAppPurchase? iap,
    FirebaseFunctions? functions,
    this.onError,
  })  : _iap = iap ?? InAppPurchase.instance,
        _functions =
            functions ?? FirebaseFunctions.instanceFor(region: 'asia-south1') {
    _sub = _iap.purchaseStream.listen(
      _onPurchases,
      onError: (Object e) => onError?.call(e.toString()),
    );
  }

  final InAppPurchase _iap;
  final AuthBackend auth;
  final FirebaseFunctions _functions;
  final void Function(String message)? onError;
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
            rawPrice: p.rawPrice,
            rawProduct: p,
          ),
        )
        .toList();
  }

  @override
  Future<void> buy(StoreProductInfo product) async {
    final raw = product.rawProduct;
    if (raw == null) throw StateError('Product details unavailable');
    final user = auth.currentUser ?? await auth.ensureSignedIn();
    if (user == null) throw StateError('Sign in before checkout');
    final started = await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(
        productDetails: raw,
        // Play renewal notifications use this identifier to find the user.
        applicationUserName: defaultTargetPlatform == TargetPlatform.android
            ? user.uid
            : null,
      ),
    );
    if (!started) throw StateError('Store did not start checkout');
  }

  @override
  Future<void> restore() async {
    final user = auth.currentUser ?? await auth.ensureSignedIn();
    if (user == null) throw StateError('Sign in before restoring');
    await _iap.restorePurchases();
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      if (p.status == PurchaseStatus.error) {
        onError?.call(p.error?.message ?? 'Purchase failed');
      } else if (p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored) {
        try {
          await _verifyOnServer(p);
        } catch (_) {
          // Leave unverified transactions pending for a later restore.
          onError?.call('Could not verify purchase. Please try Restore.');
          continue;
        }
      }
      if (p.pendingCompletePurchase) {
        try {
          await _iap.completePurchase(p);
        } catch (_) {
          onError?.call('Could not finish purchase. Please try Restore.');
        }
      }
    }
  }

  Future<void> _verifyOnServer(PurchaseDetails p) async {
    final token = p.verificationData.serverVerificationData;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final receipt = await appleReceiptForVerification(token, () async {
        final store = _iap
            .getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>();
        return (await store.refreshPurchaseVerificationData())
            ?.serverVerificationData;
      });
      await _functions.httpsCallable('verifyApplePurchase').call<void>({
        'receiptData': receipt,
        'productId': p.productID,
        'transactionId': p.purchaseID,
      });
    } else {
      await _functions.httpsCallable('verifyPlayPurchase').call<void>({
        'purchaseToken': token,
        'productId': p.productID,
        'transactionId': p.purchaseID,
      });
    }
  }

  @override
  void dispose() {
    unawaited(_sub.cancel());
  }
}

final billingErrorsProvider = Provider((ref) {
  final errors = StreamController<String>.broadcast();
  ref.onDispose(errors.close);
  return errors;
});

final billingBackendProvider = Provider<BillingBackend>((ref) {
  if (Firebase.apps.isEmpty) return StubBillingBackend();
  final errors = ref.watch(billingErrorsProvider);
  final backend = StoreBillingBackend(
    auth: ref.watch(authBackendProvider),
    onError: (message) {
      if (!errors.isClosed) errors.add(message);
    },
  );
  ref.onDispose(backend.dispose);
  return backend;
});
