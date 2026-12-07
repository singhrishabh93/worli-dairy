import type { FastifyInstance, FastifyRequest } from "fastify";
import { z } from "zod";
import { requireRole } from "../../plugins/auth.js";
import { badRequest } from "../../lib/errors.js";
import { toISTDate } from "../../lib/time.js";
import {
  getLoadSummary,
  getRoute,
  markDelivered,
  markNotDelivered,
  syncBatch,
  type SyncAction,
} from "./delivery.service.js";

function riderId(req: FastifyRequest): string {
  const id = req.user.riderId;
  if (!id) throw badRequest("NOT_RIDER", "This action requires a rider account");
  return id;
}

const notDeliveredReasons = [
  "CUSTOMER_UNAVAILABLE",
  "GATE_LOCKED",
  "ADDRESS_NOT_FOUND",
] as const;

const dateQuery = z.object({ date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional() });

export async function riderRoutes(app: FastifyInstance) {
  app.addHook("preHandler", requireRole("RIDER"));

  // Today's route (ordered stops).
  app.get("/route", async (req) => {
    const { date } = dateQuery.parse(req.query);
    return { date: date ?? toISTDate(), stops: await getRoute(riderId(req), date ?? toISTDate()) };
  });

  // Load summary at shift start.
  app.get("/load-summary", async (req) => {
    const { date } = dateQuery.parse(req.query);
    return getLoadSummary(riderId(req), date ?? toISTDate());
  });

  app.post("/deliveries/:id/deliver", async (req) => {
    const { id } = z.object({ id: z.string() }).parse(req.params);
    const body = z
      .object({
        clientActionId: z.string().optional(),
        actionAt: z.string().optional(),
        lat: z.number().optional(),
        lng: z.number().optional(),
        photoUrl: z.string().url().optional(),
      })
      .parse(req.body ?? {});
    return markDelivered(riderId(req), id, body);
  });

  app.post("/deliveries/:id/not-delivered", async (req) => {
    const { id } = z.object({ id: z.string() }).parse(req.params);
    const body = z
      .object({
        clientActionId: z.string().optional(),
        actionAt: z.string().optional(),
        reason: z.enum(notDeliveredReasons),
      })
      .parse(req.body);
    return markNotDelivered(riderId(req), id, body);
  });

  // Offline queue flush — idempotent batch.
  app.post("/sync", async (req) => {
    const body = z
      .object({
        actions: z.array(
          z.object({
            type: z.enum(["deliver", "not_delivered"]),
            deliveryId: z.string(),
            clientActionId: z.string(),
            actionAt: z.string().optional(),
            reason: z.enum(notDeliveredReasons).optional(),
            lat: z.number().optional(),
            lng: z.number().optional(),
            photoUrl: z.string().url().optional(),
          }),
        ),
      })
      .parse(req.body);
    return { results: await syncBatch(riderId(req), body.actions as SyncAction[]) };
  });
}
