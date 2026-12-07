import type { FastifyInstance, FastifyRequest } from "fastify";
import { z } from "zod";
import { requireRole } from "../../plugins/auth.js";
import { badRequest } from "../../lib/errors.js";
import {
  claimSignupTrial,
  createOffer,
  getStreakSummary,
  listActiveOffersForCustomer,
  listOffersWithStats,
  updateOffer,
} from "./offer.service.js";

function customerId(req: FastifyRequest): string {
  const id = req.user.customerId;
  if (!id) throw badRequest("NOT_CONSUMER", "This action requires a consumer account");
  return id;
}

const offerTypes = ["SIGNUP_TRIAL", "RECHARGE_BONUS", "PREPAID_FREE_DAYS"] as const;
const eligibilities = ["ALL", "NEW_CUSTOMER"] as const;
const dateStr = z.string().regex(/^\d{4}-\d{2}-\d{2}$/);

const offerBody = z.object({
  code: z.string().optional(),
  title: z.string().min(1),
  type: z.enum(offerTypes),
  valuePaise: z.number().int().min(0).default(0),
  thresholdPaise: z.number().int().min(0).default(0),
  trialDays: z.number().int().min(0).default(0),
  eligibility: z.enum(eligibilities).default("ALL"),
  usageLimitPerCustomer: z.number().int().min(1).default(1),
  startDate: dateStr,
  endDate: dateStr,
  active: z.boolean().default(true),
});

export async function offerRoutes(app: FastifyInstance) {
  // --- Consumer ---
  app.get("/", { preHandler: requireRole("CONSUMER") }, async (req) => ({
    offers: await listActiveOffersForCustomer(customerId(req)),
  }));

  app.post(
    "/claim-trial",
    { preHandler: requireRole("CONSUMER") },
    async (req) => {
      const { offerId } = z
        .object({ offerId: z.string().optional() })
        .parse(req.body ?? {});
      return claimSignupTrial(customerId(req), offerId);
    },
  );

  app.get(
    "/streak",
    { preHandler: requireRole("CONSUMER") },
    async (req) => getStreakSummary(customerId(req)),
  );

  // --- Admin ---
  app.get("/admin", { preHandler: requireRole("ADMIN") }, async () => ({
    offers: await listOffersWithStats(),
  }));

  app.post(
    "/admin",
    { preHandler: requireRole("ADMIN") },
    async (req, reply) => {
      const body = offerBody.parse(req.body);
      const offer = await createOffer(body);
      return reply.code(201).send({ offer });
    },
  );

  app.patch(
    "/admin/:id",
    { preHandler: requireRole("ADMIN") },
    async (req) => {
      const { id } = z.object({ id: z.string() }).parse(req.params);
      const patch = offerBody.partial().parse(req.body);
      return { offer: await updateOffer(id, patch) };
    },
  );
}
