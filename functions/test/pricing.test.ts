import { describe, it, expect } from "vitest";
import * as crypto from "crypto";
import { currencyFor, razorpayAllowed, razorpayPlan, splitTaxMicros } from "../src/pricing";
import { safeEqual } from "../src/razorpay";

describe("pricing", () => {
  it("INR only for India, USD elsewhere", () => {
    expect(currencyFor("IN")).toBe("INR");
    expect(currencyFor("us")).toBe("USD");
    expect(currencyFor("AE")).toBe("USD");
  });
  it("Razorpay only in enrolled countries", () => {
    expect(razorpayAllowed("IN")).toBe(true);
    expect(razorpayAllowed("FR")).toBe(false);
  });
  it("picks test vs live plan ids", () => {
    expect(razorpayPlan("IN", "yearly", false).planId).toBe("plan_TEST_INR_YEARLY");
    expect(razorpayPlan("US", "monthly", true).amountMinor).toBe(499);
  });
  it("splits GST-inclusive ₹499 into pre-tax + tax micros", () => {
    const { preTaxMicros, taxMicros } = splitTaxMicros(49900, "IN");
    expect(preTaxMicros + taxMicros).toBe(499_000_000);
    expect(preTaxMicros).toBe(Math.round(499_000_000 / 1.18));
  });
});

describe("checkout signature", () => {
  it("matches Razorpay's payment_id|subscription_id HMAC", () => {
    const secret = "test_secret";
    const sig = crypto.createHmac("sha256", secret).update("pay_1|sub_1").digest("hex");
    const again = crypto.createHmac("sha256", secret).update("pay_1|sub_1").digest("hex");
    expect(safeEqual(sig, again)).toBe(true);
    expect(safeEqual(sig, sig.replace(/.$/, "0"))).toBe(sig.endsWith("0"));
  });
});
