# 05 — Payments: Razorpay + Google Play Billing, INR in India, USD elsewhere

Read this fully before writing payment code. Policies here were checked in December 2026 — re-check the linked pages before launch.

## The rule that shapes everything
Unloud sells a digital subscription inside an app distributed on Google Play. Google Play's Payments policy requires Google Play Billing for that, **except** in countries where Google runs an alternative-billing program, and then only through that program's APIs:

| User's Play country | What we may offer | Notes |
|---|---|---|
| **India** | Google Play Billing **and** Razorpay side by side (user choice billing) | Available since Jan 2023. Google still charges a service fee on Razorpay sales (4 % lower than its normal fee). Every Razorpay transaction must be reported to Google — India's deadline is **24 hours**. |
| **United States** | Alternative billing (Razorpay) — Play Billing not required | Enroll in the US alternative billing program; report transactions and pay the program fee. |
| UK, EEA | Billing choice (Play + Razorpay) | Listed from 30 Jun 2026. |
| Australia, Japan | Billing choice | Listed from 30 Sep 2026. |
| Brazil, Indonesia, South Africa, South Korea | User choice billing | Check each program page. |
| **Everyone else** | **Google Play Billing only** | Razorpay must not be offered. |

So the product decision is:
- **India → INR.** Razorpay (UPI AutoPay + cards + netbanking mandates) is the hero option; Google Play Billing is shown next to it (Google's choice screen).
- **Rest of world → USD.** Razorpay in USD (international cards) only in countries where we are enrolled (start with the US); Google Play Billing everywhere else, priced from a USD base (Play shows the buyer's local currency where it supports one).
- Google Play Billing is **always** integrated. It is also the only option until our Play Console enrollments are approved.

References (check before launch):
- Alternative billing countries (Play Help): https://support.google.com/googleplay/answer/11174377
- India program: https://support.google.com/googleplay/android-developer/answer/13306652 · User choice overview: https://support.google.com/googleplay/android-developer/answer/13821247
- US policy update: https://support.google.com/googleplay/android-developer/answer/15582165
- Billing choice program: https://developer.android.com/google/play/billing/billingchoice
- User choice in-app integration: https://developer.android.com/google/play/billing/alternative/alternative-billing-with-user-choice-in-app
- Reporting backend: https://developer.android.com/google/play/billing/outside-gpb-backend · API: https://developers.google.com/android-publisher/api-ref/rest/v3/externaltransactions
- Razorpay Subscriptions: https://razorpay.com/docs/payments/subscriptions/ · International payments: https://razorpay.com/docs/payments/international-payments/

## Prices (config — change in one place)
| Region | Plan | Google Play (Console) | Razorpay plan |
|---|---|---|---|
| India | Yearly + 3-day trial | ₹499 | `INR 49900` paise, period yearly |
| India | Monthly | ₹99 | `INR 9900`, monthly |
| Rest of world | Yearly + 3-day trial | $19.99 default (Play derives local prices) | `USD 1999` cents, yearly |
| Rest of world | Monthly | $4.99 | `USD 499`, monthly |

All prices are suggestions; edit `functions/src/pricing.ts` and Play Console together. Prices are GST/tax inclusive for display.

## Accounts & setup checklist (owner does these, not Claude Code)
1. **Razorpay**: activate account (KYC), enable **Subscriptions**, request **International payments** (needed for USD; settlements still arrive in INR; UPI AutoPay works only in INR). Create 4 plans (above) in test and live mode; copy plan ids into `pricing.ts`. Create a webhook → `https://<region>-<project>.cloudfunctions.net/razorpayWebhook`, secret saved as a Functions secret, events: `subscription.authenticated`, `subscription.activated`, `subscription.charged`, `subscription.pending`, `subscription.halted`, `subscription.cancelled`, `subscription.completed`, `payment.failed`, `refund.processed`.
2. **Play Console**: create subscription `unloud_pro` with base plans `yearly` (P1Y) and `monthly` (P1M); offer `trial-3d` on `yearly` (3-day free trial, new customers only). Set USD default and India override prices.
3. **Play Console → enroll** in the India user choice billing program (and the US alternative billing program, then billing choice for UK/EEA when you want). Choose the **Google-rendered choice screen** where offered.
4. **Google Play Developer API**: link a Google Cloud project; invite the Cloud Functions runtime service account as a Play Console user with *View financial data* and *Manage orders and subscriptions* (required for the external transactions API).
5. **RTDN**: Play Console → Monetization setup → Real-time developer notifications → Pub/Sub topic `play-rtdn`.

## Client flow
```
Paywall opens
  ├─ load Play ProductDetails for unloud_pro (prices shown to the user come from here)
  ├─ country = BillingClient.getBillingConfig().countryCode   (Play country; fallback SIM → locale)
  └─ razorpayAllowed = RAZORPAY_COUNTRIES.contains(country) && remoteConfig.razorpayEnabled
User taps CTA
  ├─ razorpayAllowed == false → normal Play purchase (base plan + trial offer token)
  └─ razorpayAllowed == true  → Play Billing with user choice enabled:
        Google shows the information screen (first time) + choice screen (every purchase)
        ├─ user picks Google Play → purchase stream → verifyPlayPurchase(token) → entitlement
        └─ user picks Unloud/Razorpay → UserChoiceDetails(externalTransactionToken, products)
              → callable createRazorpaySubscription({plan, externalTransactionToken, country})
              → razorpay_flutter.open({key, subscription_id, name:"Unloud", prefill, theme:{color:"#151515"}})
              → on success → callable verifyRazorpayPayment({payment_id, subscription_id, signature})
              → UI waits on users/{uid}.pro (Firestore stream) — webhook confirms
```
- Flutter: `in_app_purchase_android` exposes `setBillingChoice(BillingChoiceMode.userChoiceBilling)` and a user-choice details stream (added in 0.3.x). Verify the current API. If the program you enroll in needs a newer Play Billing Library API than the plugin bundles (the newer billing choice program requires PBL 9.1+), write a small Kotlin `BillingChoiceBridge` around `BillingClient` and expose it on a channel.
- Never show our own custom "Pay with Razorpay" button outside Google's choice flow.
- Restore: Play → `restorePurchases()`; Razorpay → entitlement is per Firebase account, so ask the user to sign in with Google before paying with Razorpay (needed to restore on a new phone).
- Cancel (Razorpay): Settings → Subscription → "Cancel subscription" → callable `cancelRazorpaySubscription` (cancel at cycle end). Must be easy to find (Google requires you to support alternative-billing customers yourself).

## Server (Cloud Functions, TypeScript) — see `reference-code/functions/src`
| Function | Type | Job |
|---|---|---|
| `createRazorpaySubscription` | callable, auth | Pick plan by country (INR only for `IN`), trial if yearly & `!trialUsed` (`start_at = now + 3 days`), store `payments/{subId}` with the `externalTransactionToken`, return `{subscriptionId, keyId}` |
| `verifyRazorpayPayment` | callable, auth | HMAC-SHA256(`payment_id + "|" + subscription_id`, key secret) must equal `signature`; mark `payments/{id}.status = "authenticated"`; does **not** grant Pro alone |
| `razorpayWebhook` | https | Verify `X-Razorpay-Signature` = HMAC-SHA256(raw body, webhook secret); idempotent on event id; update entitlement; report to Google |
| `cancelRazorpaySubscription` | callable, auth | `subscriptions.cancel(id, true)` |
| `verifyPlayPurchase` | callable, auth | `purchases.subscriptionsv2.get`, acknowledge, write entitlement |
| `playRtdn` | Pub/Sub `play-rtdn` | Refresh entitlement on renew/cancel/expire/revoke |
| `retryExternalReports` | scheduled hourly | Re-send any Razorpay transaction not yet reported (24 h deadline) |

### Trial on Razorpay
Create the subscription with `start_at` 3 days ahead. The customer then makes an **authentication transaction** — with a future start and no upfront amount Razorpay charges a token amount (₹5) that is auto-refunded — and the first real charge happens on `start_at`. Without a trial (monthly), the authentication transaction is the plan amount itself.

### Entitlement transitions
| Event | users/{uid}.pro |
|---|---|
| `subscription.authenticated` (trial) | `active: true, status: "trial", trialEndsAt: start_at` |
| `subscription.activated` / `subscription.charged` | `active: true, status: "active", currentPeriodEnd: current_end` |
| `subscription.pending` | keep active, `status: "grace"` (Razorpay retries) |
| `subscription.halted` | `active: false, status: "halted"` |
| `subscription.cancelled` | `status: "cancelled"`, stays active until `currentPeriodEnd`, then a scheduled job flips `active: false` |
| `subscription.completed` | `active: false` |
| Play RTDN / subscriptionsv2 | map `subscriptionState` the same way |

### Reporting Razorpay transactions to Google (mandatory)
Use `androidpublisher.externaltransactions.createexternaltransaction` with parent `applications/app.unloud`:
- **Initial transaction** (first `subscription.authenticated` for a trial = amount 0, or the first `subscription.charged` without trial): `externalTransactionId` = our id (e.g. Razorpay subscription id), `recurringTransaction.externalTransactionToken` = token from the app, `externalSubscription.subscriptionType = "RECURRING"`, pre-tax amount + tax amount in micros, `transactionTime`, `userTaxAddress.regionCode` (e.g. `IN`). Free-trial starts are reported as zero-amount transactions.
- **Renewals** (`subscription.charged` after the first): new unique `externalTransactionId` (Razorpay payment id), `recurringTransaction.initialExternalTransactionId` = the initial id, no token.
- **Refunds**: `externaltransactions.refundexternaltransaction`.
- Save every report in `payments/{id}.reportedToGoogle`. The hourly retry job reports anything missing.
- Tax split: our displayed prices include tax. For India with GST registration, pre-tax = amount ÷ 1.18. Keep rates in `pricing.ts` (`TAX_INCLUSIVE_RATE`) and confirm with a chartered accountant.
- Field names above follow the API reference at the time of writing — open the reference and match it exactly.

## Firestore rules (payments part)
```
match /users/{uid} {
  allow read: if request.auth != null && request.auth.uid == uid;
  allow update: if request.auth.uid == uid
    && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['country','locale']);
  allow create: if request.auth.uid == uid && !('pro' in request.resource.data);
}
match /payments/{id} { allow read, write: if false; }
match /webhookEvents/{id} { allow read, write: if false; }
```

## Secrets & config
```
firebase functions:secrets:set RAZORPAY_KEY_SECRET
firebase functions:secrets:set RAZORPAY_WEBHOOK_SECRET
# params (.env.<project>):
RAZORPAY_KEY_ID=rzp_test_xxx
PLAY_PACKAGE_NAME=app.unloud
```
The app receives the Razorpay **key id** from `createRazorpaySubscription`; it never ships with any secret.

## Testing
- Razorpay test mode + test cards/UPI from Razorpay docs; trigger webhooks from the dashboard; run functions in the emulator with `ngrok`-style tunnel or deploy to a test project.
- Play: license testers + internal testing track; test the user-choice flow with a tester account whose Play country is India.
- Unit tests: signature verification (good/bad), plan selection by country (IN → INR, US → USD, FR without enrollment → Play only), entitlement mapping table, report payload builder (initial vs renewal vs trial).
