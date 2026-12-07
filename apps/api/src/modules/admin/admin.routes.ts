import type { FastifyInstance } from "fastify";
import { z } from "zod";
import { requireRole } from "../../plugins/auth.js";
import { nowIST, toISTDate, tomorrowISTDate } from "../../lib/time.js";
import { generatePlanForDate } from "../plan/plan.service.js";
import { sweepMissedWindow } from "../deliveries/delivery.service.js";
import {
  addRider,
  assignCustomerToRider,
  demandToCsv,
  getDashboard,
  getDeliveryStatus,
  getDemand,
  getReports,
  listCustomers,
  listRiders,
  manualWalletAdjust,
} from "./admin.service.js";

const dateQ = z.object({ date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional() });

export async function adminRoutes(app: FastifyInstance) {
  app.addHook("preHandler", requireRole("ADMIN"));

  app.get("/dashboard", async () => getDashboard());

  // Customers + manual wallet adjustment.
  app.get("/customers", async () => ({ customers: await listCustomers() }));

  app.post("/customers/:id/wallet", async (req) => {
    const { id } = z.object({ id: z.string() }).parse(req.params);
    const { amountPaise, reason } = z
      .object({ amountPaise: z.number().int(), reason: z.string().min(1) })
      .parse(req.body);
    return manualWalletAdjust(id, amountPaise, reason);
  });

  // Procurement / packing sheet (defaults to tomorrow).
  app.get("/demand", async (req) => {
    const { date } = dateQ.parse(req.query);
    return getDemand(date ?? tomorrowISTDate(nowIST()));
  });

  app.get("/demand.csv", async (req, reply) => {
    const { date } = dateQ.parse(req.query);
    const demand = await getDemand(date ?? tomorrowISTDate(nowIST()));
    reply.header("content-type", "text/csv");
    reply.header(
      "content-disposition",
      `attachment; filename="demand-${demand.date}.csv"`,
    );
    return demandToCsv(demand);
  });

  // Riders.
  app.get("/riders", async () => ({ riders: await listRiders() }));

  app.post("/riders", async (req, reply) => {
    const { name, phone } = z
      .object({ name: z.string().min(1), phone: z.string().regex(/^\+?\d{10,15}$/) })
      .parse(req.body);
    return reply.code(201).send(await addRider(name, phone));
  });

  app.post("/riders/assign", async (req) => {
    const { customerId, riderId } = z
      .object({ customerId: z.string(), riderId: z.string() })
      .parse(req.body);
    return assignCustomerToRider(customerId, riderId);
  });

  // Live delivery status + reports (default today).
  app.get("/delivery-status", async (req) => {
    const { date } = dateQ.parse(req.query);
    return getDeliveryStatus(date ?? toISTDate());
  });

  app.get("/reports", async (req) => {
    const { date } = dateQ.parse(req.query);
    return getReports(date ?? toISTDate());
  });

  // Ops: materialise/lock a date's plan, or sweep missed-window after lockout.
  app.post("/plan/generate", async (req) => {
    const { date } = dateQ.parse(req.body ?? {});
    return generatePlanForDate(date ?? tomorrowISTDate(nowIST()));
  });

  app.post("/plan/sweep", async (req) => {
    const { date } = dateQ.parse(req.body ?? {});
    return sweepMissedWindow(date ?? toISTDate());
  });
}
