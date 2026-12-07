import type { FastifyInstance, FastifyRequest } from "fastify";
import { z } from "zod";
import { requireRole } from "../../plugins/auth.js";
import { badRequest } from "../../lib/errors.js";
import {
  addAddon,
  addVacation,
  cancelVacation,
  changeQuantity,
  createSubscription,
  getCalendar,
  getDeliveryInstruction,
  listSubscriptions,
  setDeliveryInstruction,
  setSubscriptionStatus,
  skipDate,
  unskipDate,
} from "./subscription.service.js";

const frequencies = ["DAILY", "ALTERNATE_DAYS", "WEEKLY"] as const;
const deliveryInstructions = [
  "RING_BELL",
  "LEAVE_AT_DOOR",
  "HANG_ON_GATE",
  "NONE",
] as const;

/** Every consumer route needs the caller's customerId from the token. */
function customerId(req: FastifyRequest): string {
  const id = req.user.customerId;
  if (!id) throw badRequest("NOT_CONSUMER", "This action requires a consumer account");
  return id;
}

export async function subscriptionRoutes(app: FastifyInstance) {
  app.addHook("preHandler", requireRole("CONSUMER"));

  app.get("/", async (req) => ({
    subscriptions: await listSubscriptions(customerId(req)),
  }));

  app.post("/", async (req, reply) => {
    const body = z
      .object({
        productId: z.string(),
        quantity: z.number().int().min(1),
        frequency: z.enum(frequencies),
        weekdays: z.array(z.number().int().min(0).max(6)).optional(),
        startDate: z.string().optional(),
      })
      .parse(req.body);
    const result = await createSubscription(customerId(req), body);
    return reply.code(201).send(result);
  });

  app.patch("/:id", async (req) => {
    const { id } = z.object({ id: z.string() }).parse(req.params);
    const body = z
      .object({
        quantity: z.number().int().min(1).optional(),
        status: z.enum(["ACTIVE", "PAUSED", "CANCELLED"]).optional(),
      })
      .parse(req.body);
    if (body.quantity !== undefined) {
      return changeQuantity(customerId(req), id, body.quantity);
    }
    if (body.status !== undefined) {
      return setSubscriptionStatus(customerId(req), id, body.status);
    }
    throw badRequest("NOTHING_TO_UPDATE", "Provide quantity or status");
  });

  app.post("/:id/skip", async (req) => {
    const { id } = z.object({ id: z.string() }).parse(req.params);
    const { date } = z.object({ date: z.string() }).parse(req.body);
    return skipDate(customerId(req), id, date);
  });

  app.post("/:id/unskip", async (req) => {
    const { id } = z.object({ id: z.string() }).parse(req.params);
    const { date } = z.object({ date: z.string() }).parse(req.body);
    return unskipDate(customerId(req), id, date);
  });

  // --- Vacations ---
  app.post("/vacations", async (req, reply) => {
    const { fromDate, toDate } = z
      .object({ fromDate: z.string(), toDate: z.string() })
      .parse(req.body);
    const result = await addVacation(customerId(req), fromDate, toDate);
    return reply.code(201).send(result);
  });

  app.delete("/vacations/:id", async (req) => {
    const { id } = z.object({ id: z.string() }).parse(req.params);
    return cancelVacation(customerId(req), id);
  });

  // --- One-time add-on ---
  app.post("/addons", async (req, reply) => {
    const body = z
      .object({
        productId: z.string(),
        quantity: z.number().int().min(1),
        date: z.string(),
      })
      .parse(req.body);
    const result = await addAddon(customerId(req), body);
    return reply.code(201).send(result);
  });

  // --- Delivery instruction (per customer) ---
  app.get("/instruction", async (req) => getDeliveryInstruction(customerId(req)));

  app.patch("/instruction", async (req) => {
    const { instruction } = z
      .object({ instruction: z.enum(deliveryInstructions) })
      .parse(req.body);
    return setDeliveryInstruction(customerId(req), instruction);
  });

  // --- Delivery calendar ---
  app.get("/calendar", async (req) => {
    const { from, to } = z
      .object({ from: z.string(), to: z.string() })
      .parse(req.query);
    return { days: await getCalendar(customerId(req), from, to) };
  });
}
