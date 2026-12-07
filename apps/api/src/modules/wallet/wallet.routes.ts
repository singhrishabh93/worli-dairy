import type { FastifyInstance, FastifyRequest } from "fastify";
import { z } from "zod";
import { prisma } from "../../lib/prisma.js";
import { requireRole } from "../../plugins/auth.js";
import { badRequest } from "../../lib/errors.js";
import { getWalletSummary, listTransactions } from "./wallet.service.js";

function customerId(req: FastifyRequest): string {
  const id = req.user.customerId;
  if (!id) throw badRequest("NOT_CONSUMER", "This action requires a consumer account");
  return id;
}

export async function walletRoutes(app: FastifyInstance) {
  app.addHook("preHandler", requireRole("CONSUMER"));

  // Balance + low-balance warning + recent lines.
  app.get("/", async (req) => getWalletSummary(customerId(req)));

  // Full ledger (statement feed).
  app.get("/transactions", async (req) => {
    const { limit } = z
      .object({ limit: z.coerce.number().int().min(1).max(200).default(50) })
      .parse(req.query);
    return { transactions: await listTransactions(customerId(req), limit) };
  });

  // Monthly statement: all lines in a calendar month + credit/debit totals.
  app.get("/statement", async (req) => {
    const { month } = z
      .object({ month: z.string().regex(/^\d{4}-\d{2}$/, "month must be YYYY-MM") })
      .parse(req.query);
    const start = new Date(`${month}-01T00:00:00.000Z`);
    const end = new Date(start);
    end.setUTCMonth(end.getUTCMonth() + 1);

    const txns = await prisma.walletTransaction.findMany({
      where: { customerId: customerId(req), createdAt: { gte: start, lt: end } },
      orderBy: { createdAt: "asc" },
    });

    const creditsPaise = txns
      .filter((t) => t.amountPaise > 0)
      .reduce((n, t) => n + t.amountPaise, 0);
    const debitsPaise = txns
      .filter((t) => t.amountPaise < 0)
      .reduce((n, t) => n + t.amountPaise, 0);

    return { month, creditsPaise, debitsPaise, netPaise: creditsPaise + debitsPaise, transactions: txns };
  });
}
