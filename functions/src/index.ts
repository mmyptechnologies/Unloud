// Unloud Cloud Functions entry point.
import { initializeApp } from "firebase-admin/app";

initializeApp();

// Razorpay exports paused until Secret Manager API & keys are configured.
// export {
//   createRazorpaySubscription,
//   verifyRazorpayPayment,
//   cancelRazorpaySubscription,
//   razorpayWebhook,
//   retryExternalReports,
//   expireCancelled,
// } from "./razorpay";
export { verifyPlayPurchase, playRtdn } from "./playBilling";
export { verifyApplePurchase } from "./appleBilling";
export { adminSubscriptionSummary } from "./subscriptionsDb";
export { deleteAccount } from "./account";
