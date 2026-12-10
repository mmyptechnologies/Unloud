// Report Razorpay (alternative billing) transactions to Google Play — mandatory (docs/05).
// API: https://developers.google.com/android-publisher/api-ref/rest/v3/externaltransactions
import { androidpublisher, auth } from "@googleapis/androidpublisher";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { splitTaxMicros } from "./pricing";

const PACKAGE = process.env.PLAY_PACKAGE_NAME ?? "app.unloud";

function client() {
  const a = new auth.GoogleAuth({ scopes: ["https://www.googleapis.com/auth/androidpublisher"] });
  return androidpublisher({ version: "v3", auth: a });
}

export interface ReportInput {
  externalTransactionId: string; // unique per transaction (our id)
  amountMinor: number; // tax-inclusive, paise/cents; 0 for trial start
  currency: string; // "INR" | "USD"
  country: string; // buyer country, e.g. "IN"
  transactionTimeMs: number;
  /** Initial transaction only: token from the app's user-choice details. */
  externalTransactionToken?: string;
  /** Renewals only: id we used for the initial transaction. */
  initialExternalTransactionId?: string;
  /** Firestore doc id in payments/ to log the report on. */
  paymentDocId: string;
}

export async function reportExternalTransaction(r: ReportInput): Promise<void> {
  if (!r.externalTransactionToken === !r.initialExternalTransactionId) {
    throw new Error("Provide exactly one of externalTransactionToken (initial) or initialExternalTransactionId (renewal)");
  }
  const { preTaxMicros, taxMicros } = splitTaxMicros(r.amountMinor, r.country);
  const price = (micros: number) => ({ priceMicros: String(micros), currency: r.currency });

  await client().externaltransactions.createexternaltransaction({
    parent: `applications/${PACKAGE}`,
    externalTransactionId: r.externalTransactionId,
    requestBody: {
      originalPreTaxAmount: price(preTaxMicros),
      originalTaxAmount: price(taxMicros),
      transactionTime: new Date(r.transactionTimeMs).toISOString(),
      userTaxAddress: { regionCode: r.country.toUpperCase() },
      recurringTransaction: {
        externalSubscription: { subscriptionType: "RECURRING" },
        ...(r.externalTransactionToken
          ? { externalTransactionToken: r.externalTransactionToken }
          : { initialExternalTransactionId: r.initialExternalTransactionId }),
      },
    },
  });

  await getFirestore()
    .doc(`payments/${r.paymentDocId}`)
    .set(
      {
        reportedToGoogle: FieldValue.arrayUnion({
          id: r.externalTransactionId,
          amountMinor: r.amountMinor,
          at: Date.now(),
        }),
      },
      { merge: true },
    );
}

/** Full refund of a reported transaction. */
export async function reportRefund(externalTransactionId: string): Promise<void> {
  await client().externaltransactions.refundexternaltransaction({
    name: `applications/${PACKAGE}/externalTransactions/${externalTransactionId}`,
    requestBody: { refundTime: new Date().toISOString(), fullRefund: {} },
  });
}
