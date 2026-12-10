import { getAuth } from "firebase-admin/auth";
import { getFirestore } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

/**
 * Deletes the caller's Firestore user record and Firebase Auth account.
 * Play Store / App Store subscriptions continue until their current period ends.
 */
export const deleteAccount = onCall(
  { region: "asia-south1" },
  async (req) => {
    const uid = req.auth?.uid;
    if (!uid) {
      throw new HttpsError("unauthenticated", "Sign in first.");
    }

    const db = getFirestore();
    await db.recursiveDelete(db.collection("users").doc(uid));
    await getAuth().deleteUser(uid);
    return { deleted: true };
  },
);
