// Razorpay subscriptions for Unloud (docs/05). Region: Mumbai for Indian users.
import * as crypto from "crypto";
import Razorpay from "razorpay";
import { z } from "zod";
import { onCall, onRequest, HttpsError } from "firebase-functions/v2/https";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { defineSecret, defineString } from "firebase-functions/params";
import { logger } from "firebase-functions";
import { getFirestore, FieldValue, type Transaction } from "firebase-admin/firestore";
import { razorpayAllowed, razorpayPlan, currencyFor, TRIAL_DAYS, type Plan } from "./pricing";
import { setPro, markTrialUsed, tsFromSeconds } from "./entitlements";
import { reportExternalTransaction, reportRefund, type ReportInput } from "./playReporting";

const RAZORPAY_KEY_ID = defineString("RAZORPAY_KEY_ID");
const RAZORPAY_KEY_SECRET = defineSecret("RAZORPAY_KEY_SECRET");
const RAZORPAY_WEBHOOK_SECRET = defineSecret("RAZORPAY_WEBHOOK_SECRET");
const REGION = "asia-south1";

const db = () => getFirestore();
const rzp = () => new Razorpay({ key_id: RAZORPAY_KEY_ID.value(), key_secret: RAZORPAY_KEY_SECRET.value() });
const isLive = () => RAZORPAY_KEY_ID.value().startsWith("rzp_live_");

function hmacHex(secret: string, data: string | Buffer) {
  return crypto.createHmac("sha256", secret).update(data).digest("hex");
}
export function safeEqual(a: string, b: string) {
  const ab = Buffer.from(a);
  const bb = Buffer.from(b);
  return ab.length === bb.length && crypto.timingSafeEqual(ab, bb);
}

// ---------------------------------------------------------------- create
const CreateInput = z.object({
  plan: z.enum(["yearly", "monthly"]),
  country: z.string().length(2),
  externalTransactionToken: z.string().min(1), // from Google's user-choice details
});

export const createRazorpaySubscription = onCall(
  { region: REGION, secrets: [RAZORPAY_KEY_SECRET] },
  async (req) => {
    const uid = req.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in first.");
    const input = CreateInput.safeParse(req.data);
    if (!input.success) throw new HttpsError("invalid-argument", input.error.message);
    const { plan, externalTransactionToken } = input.data;
    const country = input.data.country.toUpperCase();
    if (!razorpayAllowed(country)) throw new HttpsError("failed-precondition", "Razorpay not available in this country.");

    const user = (await db().doc(`users/${uid}`).get()).data() ?? {};
    if (user.pro?.active) throw new HttpsError("already-exists", "Already subscribed.");

    const cfg = razorpayPlan(country, plan as Plan, isLive());
    const trial = plan === "yearly" && !user.trialUsed;
    const startAt = trial ? Math.floor(Date.now() / 1000) + TRIAL_DAYS * 86400 : undefined;

    const sub = await rzp().subscriptions.create({
      plan_id: cfg.planId,
      total_count: cfg.totalCount,
      quantity: 1,
      customer_notify: 1,
      ...(startAt ? { start_at: startAt } : {}),
      notes: { uid, plan, country },
    });

    await db().doc(`payments/${sub.id}`).set({
      uid,
      plan,
      country,
      currency: cfg.currency,
      amountMinor: cfg.amountMinor,
      trial,
      startAt: startAt ?? null,
      authHandled: false,
      status: "created",
      externalTransactionToken,
      initialExternalTransactionId: null,
      reportedToGoogle: [],
      pendingReports: [],
      createdAt: FieldValue.serverTimestamp(),
    });

    return { subscriptionId: sub.id, keyId: RAZORPAY_KEY_ID.value(), currency: cfg.currency, amountMinor: cfg.amountMinor, trial };
  },
);

// ---------------------------------------------------------------- verify (checkout callback)
const VerifyInput = z.object({
  razorpay_payment_id: z.string(),
  razorpay_subscription_id: z.string(),
  razorpay_signature: z.string(),
});

export const verifyRazorpayPayment = onCall(
  { region: REGION, secrets: [RAZORPAY_KEY_SECRET] },
  async (req) => {
    const uid = req.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in first.");
    const v = VerifyInput.safeParse(req.data);
    if (!v.success) throw new HttpsError("invalid-argument", v.error.message);
    const { razorpay_payment_id: pid, razorpay_subscription_id: sid, razorpay_signature: sig } = v.data;

    const expected = hmacHex(RAZORPAY_KEY_SECRET.value(), `${pid}|${sid}`);
    if (!safeEqual(expected, sig)) throw new HttpsError("permission-denied", "Bad signature.");

    const ref = db().doc(`payments/${sid}`);
    const doc = await ref.get();
    if (!doc.exists || doc.data()?.uid !== uid) throw new HttpsError("not-found", "Unknown subscription.");
    await ref.update({ authPaymentId: pid });
    // A verified signature proves the authentication payment succeeded. For trials Razorpay may send
    // no charge webhook until start_at, so start the trial here (idempotent with the webhook).
    await onAuthenticated(sid);
    // Paid starts are confirmed by subscription.activated / subscription.charged webhooks.
    return { ok: true };
  },
);

/** Runs once per subscription (from the checkout verify OR the subscription.authenticated webhook). */
async function onAuthenticated(subId: string) {
  const ref = db().doc(`payments/${subId}`);
  const pay = await db().runTransaction(async (tx: Transaction) => {
    const d = (await tx.get(ref)).data();
    if (!d || d.authHandled) return null;
    tx.update(ref, { authHandled: true, status: "authenticated" });
    return d;
  });
  if (!pay || !pay.trial) return;

  await setPro(pay.uid, {
    active: true,
    status: "trial",
    source: "razorpay",
    plan: pay.plan,
    currency: pay.currency,
    razorpaySubscriptionId: subId,
    trialEndsAt: tsFromSeconds(pay.startAt),
    currentPeriodEnd: tsFromSeconds(pay.startAt),
  });
  await markTrialUsed(pay.uid);
  // Free-trial start = zero-amount initial transaction reported to Google.
  const initialId = `${subId}_trial`;
  await ref.update({ initialExternalTransactionId: initialId });
  await safeReport({
    externalTransactionId: initialId,
    amountMinor: 0,
    currency: pay.currency,
    country: pay.country,
    transactionTimeMs: Date.now(),
    externalTransactionToken: pay.externalTransactionToken,
    paymentDocId: subId,
  });
}

// ---------------------------------------------------------------- cancel
export const cancelRazorpaySubscription = onCall(
  { region: REGION, secrets: [RAZORPAY_KEY_SECRET] },
  async (req) => {
    const uid = req.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in first.");
    const user = (await db().doc(`users/${uid}`).get()).data();
    const sid: string | undefined = user?.pro?.razorpaySubscriptionId;
    if (!sid) throw new HttpsError("not-found", "No Razorpay subscription.");
    await rzp().subscriptions.cancel(sid, true); // cancel at cycle end
    return { ok: true };
  },
);

// ---------------------------------------------------------------- webhook
type RzpSubscription = {
  id: string;
  status: string;
  start_at?: number | null;
  current_end?: number | null;
  notes?: Record<string, string>;
};
type RzpPayment = { id: string; amount: number; currency: string; created_at: number };

export const razorpayWebhook = onRequest(
  { region: REGION, secrets: [RAZORPAY_WEBHOOK_SECRET] },
  async (req, res) => {
    const signature = req.get("x-razorpay-signature") ?? "";
    const expected = hmacHex(RAZORPAY_WEBHOOK_SECRET.value(), req.rawBody);
    if (!safeEqual(expected, signature)) {
      res.status(400).send("bad signature");
      return;
    }

    const eventId = req.get("x-razorpay-event-id") ?? crypto.createHash("sha256").update(req.rawBody).digest("hex");
    try {
      await db().doc(`webhookEvents/${eventId}`).create({ at: FieldValue.serverTimestamp() });
    } catch {
      res.status(200).send("duplicate");
      return; // already processed
    }

    const body = req.body as {
      event: string;
      payload: {
        subscription?: { entity: RzpSubscription };
        payment?: { entity: RzpPayment };
        refund?: { entity: { payment_id: string } };
      };
    };

    try {
      await handleEvent(body.event, body.payload);
      res.status(200).send("ok");
    } catch (e) {
      logger.error("webhook failed", { event: body.event, e });
      await db().doc(`webhookEvents/${eventId}`).delete(); // let Razorpay retry
      res.status(500).send("error");
    }
  },
);

async function handleEvent(
  event: string,
  p: { subscription?: { entity: RzpSubscription }; payment?: { entity: RzpPayment }; refund?: { entity: { payment_id: string } } },
) {
  if (event === "refund.processed" && p.refund) {
    await reportRefund(p.refund.entity.payment_id);
    return;
  }
  const sub = p.subscription?.entity;
  if (!sub) return;

  const ref = db().doc(`payments/${sub.id}`);
  const pay = (await ref.get()).data();
  if (!pay) {
    logger.warn("unknown subscription", { id: sub.id });
    return;
  }
  const uid: string = pay.uid;
  const base = {
    source: "razorpay" as const,
    plan: pay.plan,
    currency: pay.currency ?? currencyFor(pay.country),
    razorpaySubscriptionId: sub.id,
    currentPeriodEnd: tsFromSeconds(sub.current_end),
  };

  switch (event) {
    case "subscription.authenticated":
      await onAuthenticated(sub.id);
      return;

    case "subscription.activated":
      await ref.update({ status: "active" });
      await setPro(uid, { ...base, active: true, status: "active" });
      return;

    case "subscription.charged": {
      const payment = p.payment?.entity;
      await ref.update({ status: "active" });
      await setPro(uid, { ...base, active: true, status: "active" });
      if (!payment) return;
      const fresh = (await ref.get()).data()!;
      const isInitial = !fresh.initialExternalTransactionId;
      if (isInitial) await ref.update({ initialExternalTransactionId: payment.id });
      await safeReport({
        externalTransactionId: payment.id,
        amountMinor: payment.amount,
        currency: payment.currency,
        country: pay.country,
        transactionTimeMs: payment.created_at * 1000,
        ...(isInitial
          ? { externalTransactionToken: pay.externalTransactionToken }
          : { initialExternalTransactionId: fresh.initialExternalTransactionId }),
        paymentDocId: sub.id,
      });
      return;
    }

    case "subscription.pending":
      await setPro(uid, { ...base, active: true, status: "grace" });
      return;
    case "subscription.halted":
      await setPro(uid, { ...base, active: false, status: "halted" });
      return;
    case "subscription.cancelled":
      // Stays active until currentPeriodEnd; expireCancelled flips it.
      await setPro(uid, { ...base, active: true, status: "cancelled" });
      return;
    case "subscription.completed":
      await setPro(uid, { ...base, active: false, status: "expired" });
      return;
    default:
      return;
  }
}

/** Report now; on failure queue it for the hourly retry (India deadline: 24 h). */
async function safeReport(r: ReportInput) {
  try {
    await reportExternalTransaction(r);
  } catch (e) {
    logger.error("Play report failed, queued", { id: r.externalTransactionId, e });
    await db().doc(`payments/${r.paymentDocId}`).update({ pendingReports: FieldValue.arrayUnion(r), hasPendingReports: true });
  }
}

// ---------------------------------------------------------------- scheduled jobs
export const retryExternalReports = onSchedule({ schedule: "every 60 minutes", region: REGION }, async () => {
  const snap = await db().collection("payments").where("hasPendingReports", "==", true).get();
  for (const doc of snap.docs) {
    const pending: ReportInput[] = doc.data().pendingReports ?? [];
    const left: ReportInput[] = [];
    for (const r of pending) {
      try {
        await reportExternalTransaction(r);
      } catch (e) {
        logger.error("retry failed", { id: r.externalTransactionId, e });
        left.push(r);
      }
    }
    await doc.ref.update({ pendingReports: left, hasPendingReports: left.length > 0 });
  }
});

// Needs a composite index on users: pro.status ASC, pro.currentPeriodEnd ASC (Firebase prints the link on first run).
export const expireCancelled = onSchedule({ schedule: "every 60 minutes", region: REGION }, async () => {
  const now = new Date();
  const snap = await db()
    .collection("users")
    .where("pro.status", "==", "cancelled")
    .where("pro.currentPeriodEnd", "<=", now)
    .get();
  for (const d of snap.docs) await d.ref.update({ "pro.active": false, "pro.status": "expired" });
});
