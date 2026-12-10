// Prices & program config. Change prices here AND in Play Console (docs/05).
export type Plan = "yearly" | "monthly";
export type Currency = "INR" | "USD";

/**
 * Countries where Razorpay may be offered (Play country, ISO 3166-1 alpha-2).
 * Add a country ONLY after the matching Google Play program enrollment is approved
 * (India user choice billing, US alternative billing, UK/EEA billing choice, ...).
 */
export const RAZORPAY_COUNTRIES: ReadonlySet<string> = new Set(["IN", "US"]);

export const TRIAL_DAYS = 3;

interface RazorpayPlanConfig {
  currency: Currency;
  amountMinor: number; // paise / cents, tax inclusive
  planIdTest: string; // from Razorpay dashboard (test mode)
  planIdLive: string; // from Razorpay dashboard (live mode)
  totalCount: number; // billing cycles before the subscription completes
}

export const RAZORPAY_PLANS: Record<Currency, Record<Plan, RazorpayPlanConfig>> = {
  INR: {
    yearly: { currency: "INR", amountMinor: 49900, planIdTest: "plan_TEST_INR_YEARLY", planIdLive: "plan_LIVE_INR_YEARLY", totalCount: 10 },
    monthly: { currency: "INR", amountMinor: 9900, planIdTest: "plan_TEST_INR_MONTHLY", planIdLive: "plan_LIVE_INR_MONTHLY", totalCount: 120 },
  },
  USD: {
    yearly: { currency: "USD", amountMinor: 1999, planIdTest: "plan_TEST_USD_YEARLY", planIdLive: "plan_LIVE_USD_YEARLY", totalCount: 10 },
    monthly: { currency: "USD", amountMinor: 499, planIdTest: "plan_TEST_USD_MONTHLY", planIdLive: "plan_LIVE_USD_MONTHLY", totalCount: 120 },
  },
};

/** Tax included in displayed prices, by buyer country. Confirm with your CA before launch. */
export const TAX_INCLUSIVE_RATE: Record<string, number> = { IN: 0.18 };

export function currencyFor(country: string): Currency {
  return country.toUpperCase() === "IN" ? "INR" : "USD";
}

export function razorpayAllowed(country: string): boolean {
  return RAZORPAY_COUNTRIES.has(country.toUpperCase());
}

export function razorpayPlan(country: string, plan: Plan, live: boolean) {
  const currency = currencyFor(country);
  const cfg = RAZORPAY_PLANS[currency][plan];
  return { ...cfg, planId: live ? cfg.planIdLive : cfg.planIdTest };
}

/** Split a tax-inclusive amount (minor units) into pre-tax + tax, both in micros of the major unit. */
export function splitTaxMicros(amountMinor: number, country: string) {
  const rate = TAX_INCLUSIVE_RATE[country.toUpperCase()] ?? 0;
  const totalMicros = amountMinor * 10_000; // minor (1/100) → micros (1/1,000,000)
  const preTax = Math.round(totalMicros / (1 + rate));
  return { preTaxMicros: preTax, taxMicros: totalMicros - preTax };
}
