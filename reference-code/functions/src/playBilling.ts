// Google Play Billing verification + RTDN (docs/05). The app passes uid as obfuscatedAccountId
// (in_app_purchase: PurchaseParam(applicationUserName: uid)) so RTDN can find the user.
import { androidpublisher, auth } from "@googleapis/androidpublisher";
import { z } from "zod";
import { onCall, HttpsError } from "firebase-functions/v2/https";
import { onMessagePublished } from "firebase-functions/v2/pubsub";
import { logger } from "firebase-functions";
import { Timestamp } from "firebase-admin/firestore";
import { setPro, markTrialUsed, type ProStatus } from "./entitlements";

const PACKAGE = process.env.PLAY_PACKAGE_NAME ?? "app.unloud";
const PRODUCT_ID = "unloud_pro";
const REGION = "asia-south1";

function ap() {
  const a = new auth.GoogleAuth({ scopes: ["https://www.googleapis.com/auth/androidpublisher"] });
  return androidpublisher({ version: "v3", auth: a });
}

const STATE_MAP: Record<string, { active: boolean; status: ProStatus }> = {
  SUBSCRIPTION_STATE_ACTIVE: { active: true, status: "active" },
  SUBSCRIPTION_STATE_IN_GRACE_PERIOD: { active: true, status: "grace" },
  SUBSCRIPTION_STATE_CANCELED: { active: true, status: "cancelled" }, // still valid until expiry
  SUBSCRIPTION_STATE_ON_HOLD: { active: false, status: "halted" },
  SUBSCRIPTION_STATE_PAUSED: { active: false, status: "halted" },
  SUBSCRIPTION_STATE_EXPIRED: { active: false, status: "expired" },
  SUBSCRIPTION_STATE_PENDING: { active: false, status: "halted" },
};

/** Fetch the purchase from Google and write the entitlement. Returns the uid it belongs to. */
async function syncPlayPurchase(token: string, expectedUid?: string): Promise<string | null> {
  const { data } = await ap().purchases.subscriptionsv2.get({ packageName: PACKAGE, token });
  const uid = data.externalAccountIdentifiers?.obfuscatedExternalAccountId ?? expectedUid ?? null;
  if (!uid) {
    logger.warn("Play purchase without account id", { token: token.slice(0, 12) });
    return null;
  }
  if (expectedUid && uid !== expectedUid) throw new HttpsError("permission-denied", "Purchase belongs to another account.");

  const item = data.lineItems?.find((l) => l.productId === PRODUCT_ID) ?? data.lineItems?.[0];
  const mapped = STATE_MAP[data.subscriptionState ?? ""] ?? { active: false, status: "expired" as ProStatus };
  const expiry = item?.expiryTime ? Timestamp.fromDate(new Date(item.expiryTime)) : null;
  const basePlan = item?.offerDetails?.basePlanId === "monthly" ? "monthly" : "yearly";
  const inTrial = item?.offerDetails?.offerId === "trial-3d" && mapped.active;

  await setPro(uid, {
    active: mapped.active && (!expiry || expiry.toMillis() > Date.now()),
    status: inTrial && mapped.status === "active" ? "trial" : mapped.status,
    source: "play",
    plan: basePlan,
    currency: data.regionCode === "IN" ? "INR" : "USD",
    currentPeriodEnd: expiry,
    playPurchaseToken: token,
  });
  if (item?.offerDetails?.offerId === "trial-3d") await markTrialUsed(uid);

  if (data.acknowledgementState === "ACKNOWLEDGEMENT_STATE_PENDING") {
    await ap().purchases.subscriptions.acknowledge({ packageName: PACKAGE, subscriptionId: item?.productId ?? PRODUCT_ID, token });
  }
  return uid;
}

export const verifyPlayPurchase = onCall({ region: REGION }, async (req) => {
  const uid = req.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in first.");
  const p = z.object({ purchaseToken: z.string().min(10) }).safeParse(req.data);
  if (!p.success) throw new HttpsError("invalid-argument", p.error.message);
  await syncPlayPurchase(p.data.purchaseToken, uid);
  return { ok: true };
});

/** Real-time developer notifications (Pub/Sub topic "play-rtdn"). */
export const playRtdn = onMessagePublished({ topic: "play-rtdn", region: REGION }, async (event) => {
  const msg = event.data.message.json as {
    packageName?: string;
    subscriptionNotification?: { notificationType: number; purchaseToken: string };
    testNotification?: unknown;
  };
  if (msg.testNotification || !msg.subscriptionNotification) return;
  await syncPlayPurchase(msg.subscriptionNotification.purchaseToken);
});
