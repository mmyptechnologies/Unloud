import { Timestamp } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { markTrialUsed, setPro } from "./entitlements";
import { recordSubscriptionEvent } from "./subscriptionsDb";

const BUNDLE_ID = "app.unloud";

interface AppleVerifyResponse {
  status: number;
  latest_receipt_info?: Array<{
    product_id?: string;
    original_transaction_id?: string;
    expires_date_ms?: string;
    is_trial_period?: string;
  }>;
}

async function verifyAppleReceipt(
  receiptData: string,
  sandbox: boolean,
): Promise<AppleVerifyResponse> {
  const url = sandbox
    ? "https://sandbox.itunes.apple.com/verifyReceipt"
    : "https://buy.itunes.apple.com/verifyReceipt";
  const secret = process.env.APPLE_SHARED_SECRET;
  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      "receipt-data": receiptData,
      ...(secret ? { password: secret } : {}),
      "exclude-old-transactions": true,
    }),
  });
  if (!res.ok) {
    throw new HttpsError("unavailable", `Apple verifyReceipt HTTP ${res.status}`);
  }
  return (await res.json()) as AppleVerifyResponse;
}

/**
 * Verifies an iOS App Store purchase/restore receipt and updates `users/{uid}.pro`.
 */
export const verifyApplePurchase = onCall(
  { region: "asia-south1" },
  async (req) => {
    const uid = req.auth?.uid;
    if (!uid) {
      throw new HttpsError("unauthenticated", "Sign in first.");
    }
    const { receiptData, productId } = (req.data ?? {}) as {
      receiptData?: string;
      productId?: string;
    };
    if (!receiptData || !productId) {
      throw new HttpsError("invalid-argument", "receiptData and productId required.");
    }

    let data = await verifyAppleReceipt(receiptData, false);
    // Apple status 21007 means a sandbox receipt was sent to production.
    if (data.status === 21007) {
      data = await verifyAppleReceipt(receiptData, true);
    }
    if (data.status !== 0) {
      throw new HttpsError(
        "failed-precondition",
        `Apple receipt invalid (status ${data.status}).`,
      );
    }

    const latest = (data.latest_receipt_info ?? [])
      .filter((item) => item.product_id === productId || item.product_id === "unloud_pro")
      .sort((a, b) => Number(b.expires_date_ms ?? 0) - Number(a.expires_date_ms ?? 0))[0];

    const plan = productId.includes("month") ? "monthly" : "yearly";
    const expiresMs = Number(latest?.expires_date_ms ?? 0);
    const active = expiresMs > Date.now();
    const txId = latest?.original_transaction_id ?? `${uid}_${productId}_${expiresMs}`;
    if (!active) {
      await setPro(uid, {
        active: false,
        source: "apple",
        plan,
        currency: "USD",
        status: "expired",
        currentPeriodEnd: expiresMs ? Timestamp.fromMillis(expiresMs) : null,
      });
      await recordSubscriptionEvent({
        uid,
        plan,
        productId,
        currency: "USD",
        source: "apple",
        status: "expired",
        trialActive: false,
        transactionId: txId,
        expiresAt: expiresMs ? Timestamp.fromMillis(expiresMs) : null,
        event: "expired",
      });
      return { pro: false };
    }

    const isTrial = latest?.is_trial_period === "true";
    const expiresTs = Timestamp.fromMillis(expiresMs);
    await setPro(uid, {
      active: true,
      source: "apple",
      plan,
      currency: "USD",
      status: isTrial ? "trial" : "active",
      currentPeriodEnd: expiresTs,
      appleOriginalTransactionId: txId,
    });
    await recordSubscriptionEvent({
      uid,
      plan,
      productId,
      currency: "USD",
      source: "apple",
      status: isTrial ? "trial" : "active",
      trialActive: isTrial,
      transactionId: txId,
      expiresAt: expiresTs,
      event: isTrial ? "trial_started" : "purchase",
    });
    if (isTrial) {
      await markTrialUsed(uid);
    }
    return { pro: true, expiresAt: expiresMs };
  },
);
