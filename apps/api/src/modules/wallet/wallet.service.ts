import type { Prisma, WalletTransaction, WalletTxnType } from "@prisma/client";
import { prisma } from "../../lib/prisma.js";

export interface WalletTxnInput {
  customerId: string;
  amountPaise: number; // signed: credit > 0, debit < 0
  type: WalletTxnType;
  note?: string;
  deliveryId?: string;
  paymentId?: string;
  idempotencyKey?: string;
}

/**
 * Apply a wallet transaction atomically inside an existing DB transaction.
 *
 * Idempotency is the whole point here: a delivery is charged at most once
 * (unique deliveryId), and any other money move can carry an idempotencyKey
 * (unique). If a matching transaction already exists we return it and move no
 * money — so marking a delivery twice, or replaying an offline sync, never
 * double-charges.
 */
export async function applyWalletTxnTx(
  tx: Prisma.TransactionClient,
  input: WalletTxnInput,
): Promise<WalletTransaction> {
  if (input.deliveryId) {
    const existing = await tx.walletTransaction.findUnique({
      where: { deliveryId: input.deliveryId },
    });
    if (existing) return existing;
  }
  if (input.idempotencyKey) {
    const existing = await tx.walletTransaction.findUnique({
      where: { idempotencyKey: input.idempotencyKey },
    });
    if (existing) return existing;
  }

  const customer = await tx.customer.update({
    where: { id: input.customerId },
    data: { walletBalancePaise: { increment: input.amountPaise } },
    select: { walletBalancePaise: true },
  });

  return tx.walletTransaction.create({
    data: {
      customerId: input.customerId,
      amountPaise: input.amountPaise,
      type: input.type,
      note: input.note,
      deliveryId: input.deliveryId,
      paymentId: input.paymentId,
      idempotencyKey: input.idempotencyKey,
      balanceAfterPaise: customer.walletBalancePaise,
    },
  });
}

/** Stand-alone wallet transaction (own DB transaction). */
export async function applyWalletTxn(
  input: WalletTxnInput,
): Promise<WalletTransaction> {
  try {
    return await prisma.$transaction((tx) => applyWalletTxnTx(tx, input));
  } catch (err) {
    // Lost an idempotency race: the unique constraint fired. Return the winner.
    if (
      typeof err === "object" &&
      err !== null &&
      (err as { code?: string }).code === "P2002"
    ) {
      const where = input.deliveryId
        ? { deliveryId: input.deliveryId }
        : input.idempotencyKey
          ? { idempotencyKey: input.idempotencyKey }
          : null;
      if (where) {
        const existing = await prisma.walletTransaction.findUnique({ where });
        if (existing) return existing;
      }
    }
    throw err;
  }
}

/** Frequency-weighted estimate of a customer's average daily spend (paise). */
export async function estimateDailyCostPaise(customerId: string): Promise<number> {
  const subs = await prisma.subscription.findMany({
    where: { customerId, status: "ACTIVE" },
    include: { product: true },
  });
  let perDay = 0;
  for (const s of subs) {
    const line = s.quantity * s.product.pricePaise;
    const factor =
      s.frequency === "DAILY"
        ? 1
        : s.frequency === "ALTERNATE_DAYS"
          ? 0.5
          : s.weekdays.length / 7; // WEEKLY
    perDay += line * factor;
  }
  return Math.round(perDay);
}

export async function listTransactions(customerId: string, limit = 50) {
  return prisma.walletTransaction.findMany({
    where: { customerId },
    orderBy: { createdAt: "desc" },
    take: limit,
  });
}

export async function getWalletSummary(customerId: string) {
  const [customer, dailyCostPaise, transactions] = await Promise.all([
    prisma.customer.findUnique({
      where: { id: customerId },
      select: { walletBalancePaise: true },
    }),
    estimateDailyCostPaise(customerId),
    listTransactions(customerId, 20),
  ]);

  const balancePaise = customer?.walletBalancePaise ?? 0;
  const daysCovered =
    dailyCostPaise > 0 ? Math.floor(balancePaise / dailyCostPaise) : null;
  // Warn when the balance covers less than 2 days of the subscription.
  const lowBalance = dailyCostPaise > 0 && balancePaise < dailyCostPaise * 2;

  return {
    balancePaise,
    dailyCostPaise,
    daysCovered,
    lowBalance,
    transactions,
  };
}
