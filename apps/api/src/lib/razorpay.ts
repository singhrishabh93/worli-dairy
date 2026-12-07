import crypto from "node:crypto";
import Razorpay from "razorpay";
import { env } from "../config/env.js";

/** Payments are optional locally: routes 400 cleanly when keys are absent. */
export const razorpayEnabled = Boolean(
  env.RAZORPAY_KEY_ID && env.RAZORPAY_KEY_SECRET,
);

let client: Razorpay | null = null;

export function razorpay(): Razorpay {
  if (!razorpayEnabled) throw new Error("Razorpay is not configured");
  if (!client) {
    client = new Razorpay({
      key_id: env.RAZORPAY_KEY_ID!,
      key_secret: env.RAZORPAY_KEY_SECRET!,
    });
  }
  return client;
}

function safeEqual(a: string, b: string): boolean {
  const ab = Buffer.from(a);
  const bb = Buffer.from(b);
  return ab.length === bb.length && crypto.timingSafeEqual(ab, bb);
}

/**
 * Verify the Checkout callback signature:
 *   HMAC_SHA256(order_id | payment_id, key_secret).
 * The secret lives only on the server, so a client cannot forge this.
 */
export function verifyCheckoutSignature(
  orderId: string,
  paymentId: string,
  signature: string,
): boolean {
  const expected = crypto
    .createHmac("sha256", env.RAZORPAY_KEY_SECRET!)
    .update(`${orderId}|${paymentId}`)
    .digest("hex");
  return safeEqual(expected, signature);
}

/** Verify a webhook using the raw request body and the webhook secret. */
export function verifyWebhookSignature(
  rawBody: string,
  signature: string,
): boolean {
  if (!env.RAZORPAY_WEBHOOK_SECRET) return false;
  const expected = crypto
    .createHmac("sha256", env.RAZORPAY_WEBHOOK_SECRET)
    .update(rawBody)
    .digest("hex");
  return safeEqual(expected, signature);
}
