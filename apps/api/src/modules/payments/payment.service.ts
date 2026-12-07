import { prisma } from "../../lib/prisma.js";
import { env } from "../../config/env.js";
import { badRequest, notFound } from "../../lib/errors.js";
import {
  razorpay,
  razorpayEnabled,
  verifyCheckoutSignature,
  verifyWebhookSignature,
} from "../../lib/razorpay.js";
import { applyWalletTxnTx } from "../wallet/wallet.service.js";
import { previewRechargeBonus } from "../offers/offer.service.js";

/** Create a Razorpay order on the server and record a pending Payment. */
export async function createRechargeOrder(
  customerId: string,
  amountPaise: number,
  offerCode?: string,
) {
  if (!razorpayEnabled) {
    throw badRequest("PAYMENTS_DISABLED", "Razorpay is not configured");
  }
  if (amountPaise < 100) {
    throw badRequest("MIN_AMOUNT", "Minimum recharge is ₹1");
  }

  const { offerId, bonusPaise, title } = await previewRechargeBonus(
    customerId,
    amountPaise,
    offerCode,
  );

  const order = await razorpay().orders.create({
    amount: amountPaise,
    currency: "INR",
    receipt: `rcpt_${Date.now()}`,
  });

  await prisma.payment.create({
    data: {
      customerId,
      razorpayOrderId: order.id,
      amountPaise,
      bonusPaise,
      offerId: offerId ?? undefined,
      status: "CREATED",
    },
  });

  return {
    orderId: order.id,
    amountPaise,
    bonusPaise,
    offerTitle: title,
    keyId: env.RAZORPAY_KEY_ID,
    currency: "INR",
  };
}

/**
 * Credit a wallet for a paid order — exactly once. The compare-and-set on
 * status (CREATED -> PAID) is the idempotency guard: whichever of the verify
 * call or the webhook arrives first credits; every later arrival is a no-op,
 * so a repeated callback/webhook can never credit twice.
 */
async function creditByOrder(orderId: string, paymentId: string) {
  const payment = await prisma.payment.findUnique({
    where: { razorpayOrderId: orderId },
  });
  if (!payment) throw notFound("Payment order not found");

  return prisma.$transaction(async (tx) => {
    const claimed = await tx.payment.updateMany({
      where: { razorpayOrderId: orderId, status: "CREATED" },
      data: { status: "PAID", razorpayPaymentId: paymentId },
    });
    if (claimed.count === 0) {
      return { credited: false, alreadyCredited: true };
    }

    await applyWalletTxnTx(tx, {
      customerId: payment.customerId,
      amountPaise: payment.amountPaise,
      type: "RECHARGE",
      note: "Wallet recharge",
      paymentId: payment.id,
      idempotencyKey: `recharge:${orderId}`,
    });

    if (payment.bonusPaise > 0) {
      await applyWalletTxnTx(tx, {
        customerId: payment.customerId,
        amountPaise: payment.bonusPaise,
        type: "OFFER_CREDIT",
        note: "Recharge bonus",
        paymentId: payment.id,
        idempotencyKey: `bonus:${orderId}`,
      });
      if (payment.offerId) {
        await tx.offerRedemption.create({
          data: {
            offerId: payment.offerId,
            customerId: payment.customerId,
            benefitPaise: payment.bonusPaise,
          },
        });
      }
    }

    return {
      credited: true,
      amountPaise: payment.amountPaise,
      bonusPaise: payment.bonusPaise,
    };
  });
}

/** Checkout callback path: verify signature on the server, then credit. */
export async function verifyAndCredit(
  customerId: string,
  input: { orderId: string; paymentId: string; signature: string },
) {
  if (!verifyCheckoutSignature(input.orderId, input.paymentId, input.signature)) {
    throw badRequest("BAD_SIGNATURE", "Payment signature verification failed");
  }
  const payment = await prisma.payment.findUnique({
    where: { razorpayOrderId: input.orderId },
  });
  if (!payment || payment.customerId !== customerId) {
    throw notFound("Payment order not found");
  }
  return creditByOrder(input.orderId, input.paymentId);
}

/** Webhook path: verify raw-body signature, then credit idempotently. */
export async function handleWebhook(rawBody: string, signature: string) {
  if (!verifyWebhookSignature(rawBody, signature)) {
    throw badRequest("BAD_WEBHOOK_SIGNATURE", "Invalid webhook signature");
  }
  const event = JSON.parse(rawBody) as {
    event?: string;
    payload?: { payment?: { entity?: { id?: string; order_id?: string } } };
  };

  if (event.event === "payment.captured" || event.event === "order.paid") {
    const entity = event.payload?.payment?.entity;
    if (entity?.order_id && entity?.id) {
      try {
        await creditByOrder(entity.order_id, entity.id);
      } catch {
        // Unknown order or race: ignore so Razorpay doesn't retry forever.
      }
    }
  }
  return { received: true };
}
