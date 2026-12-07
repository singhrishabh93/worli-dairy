import type { FastifyInstance, FastifyRequest } from "fastify";
import { z } from "zod";
import { requireRole } from "../../plugins/auth.js";
import { badRequest } from "../../lib/errors.js";
import {
  createRechargeOrder,
  handleWebhook,
  verifyAndCredit,
} from "./payment.service.js";

function customerId(req: FastifyRequest): string {
  const id = req.user.customerId;
  if (!id) throw badRequest("NOT_CONSUMER", "This action requires a consumer account");
  return id;
}

export async function paymentRoutes(app: FastifyInstance) {
  // Create an order (server-side) for a wallet recharge.
  app.post(
    "/recharge/order",
    { preHandler: requireRole("CONSUMER") },
    async (req) => {
      const body = z
        .object({
          amountPaise: z.number().int().min(100),
          offerCode: z.string().optional(),
        })
        .parse(req.body);
      return createRechargeOrder(customerId(req), body.amountPaise, body.offerCode);
    },
  );

  // Verify the Checkout callback signature on the server, then credit.
  app.post(
    "/recharge/verify",
    { preHandler: requireRole("CONSUMER") },
    async (req) => {
      const body = z
        .object({
          razorpayOrderId: z.string(),
          razorpayPaymentId: z.string(),
          razorpaySignature: z.string(),
        })
        .parse(req.body);
      return verifyAndCredit(customerId(req), {
        orderId: body.razorpayOrderId,
        paymentId: body.razorpayPaymentId,
        signature: body.razorpaySignature,
      });
    },
  );

  // Razorpay webhook (public). Uses the raw body for signature verification.
  app.post("/webhook", async (req, reply) => {
    const sig = req.headers["x-razorpay-signature"];
    const raw =
      (req as { rawBody?: Buffer }).rawBody?.toString() ??
      JSON.stringify(req.body ?? {});
    const result = await handleWebhook(raw, typeof sig === "string" ? sig : "");
    return reply.send(result);
  });
}
