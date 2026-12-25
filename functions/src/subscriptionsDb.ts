import { getAuth } from "firebase-admin/auth";
import { FieldValue, getFirestore, Timestamp } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

export interface SubscriptionAuditInput {
  uid: string;
  plan: string;
  productId: string;
  amount?: number;
  currency: string;
  source: "play" | "apple" | "razorpay";
  status: "trial" | "active" | "grace" | "cancelled" | "halted" | "expired";
  trialActive: boolean;
  transactionId: string;
  startedAt?: Timestamp | null;
  expiresAt?: Timestamp | null;
  event: string;
}

/**
 * Records centralized subscription state in `subscriptions/{uid}`, appends an
 * immutable audit event under `subscriptions/{uid}/history`, and indexes the
 * transaction ID in `subscription_transactions/{txId}` to prevent duplicates.
 */
export async function recordSubscriptionEvent(
  input: SubscriptionAuditInput,
): Promise<{ duplicate: boolean }> {
  const db = getFirestore();
  const txRef = db.collection("subscription_transactions").doc(input.transactionId);
  const subRef = db.collection("subscriptions").doc(input.uid);

  let email: string | null = null;
  try {
    const user = await getAuth().getUser(input.uid);
    email = user.email ?? null;
  } catch {
    email = null;
  }

  return db.runTransaction(async (tx) => {
    const existing = await tx.get(txRef);
    if (existing.exists) {
      const ownerUid = existing.data()?.uid;
      if (ownerUid && ownerUid !== input.uid) {
        throw new HttpsError(
          "already-exists",
          "This transaction is already linked to another Unloud account.",
        );
      }
      if (input.event === "purchase") {
        return { duplicate: true };
      }
    }

    const now = FieldValue.serverTimestamp();
    const record = {
      uid: input.uid,
      email,
      plan: input.plan,
      productId: input.productId,
      amount: input.amount ?? null,
      currency: input.currency,
      source: input.source,
      status: input.status,
      trialActive: input.trialActive,
      transactionId: input.transactionId,
      startedAt: input.startedAt ?? now,
      purchasedAt: now,
      expiresAt: input.expiresAt ?? null,
      updatedAt: now,
    };

    tx.set(subRef, record, { merge: true });
    tx.set(
      txRef,
      {
        uid: input.uid,
        email,
        productId: input.productId,
        source: input.source,
        status: input.status,
        currency: input.currency,
        amount: input.amount ?? null,
        updatedAt: now,
      },
      { merge: true },
    );
    tx.set(subRef.collection("history").doc(), {
      ...record,
      event: input.event,
    });
    return { duplicate: false };
  });
}

/**
 * Admin-only reporting endpoint for monitoring paying users, active plans,
 * free trials, expired subscriptions, and recent transactions.
 */
export const adminSubscriptionSummary = onCall(
  { region: "asia-south1" },
  async (req) => {
    if (req.auth?.token?.admin !== true) {
      throw new HttpsError("permission-denied", "Admin access required.");
    }
    const db = getFirestore();
    const snap = await db.collection("subscriptions").limit(500).get();
    let active = 0;
    let trial = 0;
    let cancelled = 0;
    let expired = 0;
    const recent: Array<Record<string, unknown>> = [];

    for (const doc of snap.docs) {
      const d = doc.data();
      switch (d.status) {
        case "active":
        case "grace":
          active++;
          break;
        case "trial":
          trial++;
          break;
        case "cancelled":
          cancelled++;
          break;
        case "expired":
        case "halted":
          expired++;
          break;
      }
      if (recent.length < 25) {
        recent.push({
          uid: doc.id,
          email: d.email ?? null,
          plan: d.plan ?? null,
          status: d.status ?? null,
          currency: d.currency ?? null,
          amount: d.amount ?? null,
          source: d.source ?? null,
          transactionId: d.transactionId ?? null,
        });
      }
    }

    return {
      totalTracked: snap.size,
      active,
      trial,
      cancelled,
      expired,
      recent,
    };
  },
);
