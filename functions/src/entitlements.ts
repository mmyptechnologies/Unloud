import { getFirestore, FieldValue, Timestamp } from "firebase-admin/firestore";
import type { Currency, Plan } from "./pricing";

export type ProStatus = "trial" | "active" | "grace" | "cancelled" | "halted" | "expired";

export interface ProEntitlement {
  active: boolean;
  source: "play" | "apple" | "razorpay";
  plan: Plan;
  currency: Currency | string;
  status: ProStatus;
  trialEndsAt?: Timestamp | null;
  currentPeriodEnd?: Timestamp | null;
  playPurchaseToken?: string;
  appleOriginalTransactionId?: string;
  razorpaySubscriptionId?: string;
}

/** The ONLY place that writes users/{uid}.pro. Clients can never write it (firestore.rules). */
export async function setPro(uid: string, pro: ProEntitlement): Promise<void> {
  await getFirestore()
    .doc(`users/${uid}`)
    .set({ pro: { ...pro, updatedAt: FieldValue.serverTimestamp() } }, { merge: true });
}

export async function markTrialUsed(uid: string): Promise<void> {
  await getFirestore().doc(`users/${uid}`).set({ trialUsed: true }, { merge: true });
}

export const tsFromSeconds = (s?: number | null) => (s ? Timestamp.fromMillis(s * 1000) : null);
