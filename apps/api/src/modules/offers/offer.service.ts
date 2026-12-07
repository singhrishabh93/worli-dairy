import type { OfferEligibility, OfferType, Prisma } from "@prisma/client";
import { prisma } from "../../lib/prisma.js";
import { badRequest, conflict, notFound } from "../../lib/errors.js";
import {
  fromISTDate,
  istDateString,
  nowIST,
  toISTDate,
  type ISTDate,
} from "../../lib/time.js";
import { applyWalletTxn, applyWalletTxnTx } from "../wallet/wallet.service.js";

// Milestone rewards land as wallet credit. Each is earned at most once
// (enforced by the unique (customerId, milestone) on Reward).
export const MILESTONES: { days: number; benefitPaise: number }[] = [
  { days: 7, benefitPaise: 1000 }, // ₹10
  { days: 30, benefitPaise: 3000 }, // ₹30 (a free curd)
  { days: 90, benefitPaise: 9000 }, // ₹90
];

export function milestonesReached(streak: number) {
  return MILESTONES.filter((m) => streak >= m.days);
}

// ---- Pure helpers (unit-tested; DB wrappers below call these) ----

/** Streak from acted deliveries newest-first: count leading DELIVERED. */
export function streakFromStatuses(
  statuses: ("DELIVERED" | "NOT_DELIVERED")[],
): number {
  let s = 0;
  for (const st of statuses) {
    if (st === "DELIVERED") s += 1;
    else break;
  }
  return s;
}

export interface BonusCandidate {
  id: string;
  valuePaise: number;
  thresholdPaise: number;
  eligibility: OfferEligibility;
  usageLimitPerCustomer: number;
  used: number;
}

/** Pick the best recharge bonus the customer qualifies for (or none). */
export function pickRechargeBonus(
  candidates: BonusCandidate[],
  amountPaise: number,
  isNew: boolean,
): { offerId: string; bonusPaise: number } | null {
  for (const o of [...candidates].sort((a, b) => b.valuePaise - a.valuePaise)) {
    if (amountPaise < o.thresholdPaise) continue;
    if (o.used >= o.usageLimitPerCustomer) continue;
    if (o.eligibility === "NEW_CUSTOMER" && !isNew) continue;
    return { offerId: o.id, bonusPaise: o.valuePaise };
  }
  return null;
}

/** Apply a milk trial flat price (or none) to delivery items -> charge + saving. */
export function applyTrialToItems(
  items: ChargeItem[],
  trialFlatPaise: number | null,
): { chargedPaise: number; savingPaise: number } {
  let charged = 0;
  let full = 0;
  for (const i of items) {
    full += i.quantity * i.unitPricePaise;
    const unit =
      trialFlatPaise != null && i.category === "MILK"
        ? trialFlatPaise
        : i.unitPricePaise;
    charged += i.quantity * unit;
  }
  return { chargedPaise: charged, savingPaise: full - charged };
}

// ---------------------------------------------------------------------------
// Recharge bonus (offer type #1) — server-computed, never trusting the client
// ---------------------------------------------------------------------------

export interface RechargeBonus {
  offerId: string | null;
  bonusPaise: number;
  title: string | null;
}

export async function previewRechargeBonus(
  customerId: string,
  amountPaise: number,
  offerCode?: string,
): Promise<RechargeBonus> {
  const today = toISTDate();
  const offers = await prisma.offer.findMany({
    where: {
      active: true,
      type: "RECHARGE_BONUS",
      startDate: { lte: today },
      endDate: { gte: today },
      ...(offerCode ? { code: offerCode } : {}),
    },
  });
  if (offers.length === 0) return { offerId: null, bonusPaise: 0, title: null };

  const isNew = await isNewCustomer(customerId);
  const candidates: BonusCandidate[] = [];
  for (const o of offers) {
    const used = await prisma.offerRedemption.count({
      where: { offerId: o.id, customerId },
    });
    candidates.push({
      id: o.id,
      valuePaise: o.valuePaise,
      thresholdPaise: o.thresholdPaise,
      eligibility: o.eligibility,
      usageLimitPerCustomer: o.usageLimitPerCustomer,
      used,
    });
  }

  const pick = pickRechargeBonus(candidates, amountPaise, isNew);
  if (!pick) return { offerId: null, bonusPaise: 0, title: null };
  const chosen = offers.find((o) => o.id === pick.offerId)!;
  return { offerId: pick.offerId, bonusPaise: pick.bonusPaise, title: chosen.title };
}

async function isNewCustomer(customerId: string): Promise<boolean> {
  const delivered = await prisma.delivery.count({
    where: { customerId, status: "DELIVERED" },
  });
  return delivered === 0;
}

// ---------------------------------------------------------------------------
// Signup trial (offer type #2) — first N days of milk at a flat ₹1 per unit
// ---------------------------------------------------------------------------

/** Claim a signup trial; validates new-customer eligibility + usage limit. */
export async function claimSignupTrial(customerId: string, offerId?: string) {
  const today = toISTDate();
  const offer = await prisma.offer.findFirst({
    where: {
      ...(offerId ? { id: offerId } : {}),
      active: true,
      type: "SIGNUP_TRIAL",
      startDate: { lte: today },
      endDate: { gte: today },
    },
  });
  if (!offer) throw notFound("No active signup trial offer");

  if (offer.eligibility === "NEW_CUSTOMER" && !(await isNewCustomer(customerId))) {
    throw conflict("NOT_ELIGIBLE", "Signup trial is for new customers only");
  }
  const used = await prisma.offerRedemption.count({
    where: { offerId: offer.id, customerId },
  });
  if (used >= offer.usageLimitPerCustomer) {
    throw conflict("USAGE_LIMIT", "Trial already claimed");
  }

  await prisma.offerRedemption.create({
    data: { offerId: offer.id, customerId, benefitPaise: 0 },
  });

  const endDate = istDateString(fromISTDate(today).add(offer.trialDays - 1, "day"));
  return {
    claimed: true,
    flatUnitPaise: offer.valuePaise,
    from: today,
    to: endDate,
    title: offer.title,
  };
}

interface ActiveTrial {
  flatUnitPaise: number;
}

/** The active milk trial price for a customer on a date, if any. */
export async function getActiveTrial(
  customerId: string,
  date: ISTDate,
): Promise<ActiveTrial | null> {
  const reds = await prisma.offerRedemption.findMany({
    where: { customerId, offer: { type: "SIGNUP_TRIAL" } },
    include: { offer: true },
  });
  for (const r of reds) {
    const start = istDateString(nowIST(r.createdAt));
    const end = istDateString(fromISTDate(start).add(r.offer.trialDays - 1, "day"));
    if (date >= start && date <= end) {
      return { flatUnitPaise: r.offer.valuePaise };
    }
  }
  return null;
}

export interface ChargeItem {
  quantity: number;
  unitPricePaise: number;
  category: string;
}

/** Charge for a delivery, applying any active trial. Returns the saving too. */
export async function computeDeliveryChargePaise(
  customerId: string,
  date: ISTDate,
  items: ChargeItem[],
): Promise<{ chargedPaise: number; savingPaise: number }> {
  const trial = await getActiveTrial(customerId, date);
  return applyTrialToItems(items, trial ? trial.flatUnitPaise : null);
}

// ---------------------------------------------------------------------------
// Streak + milestone rewards (server-calculated)
// ---------------------------------------------------------------------------

/**
 * Delivery streak = the number of most-recent delivery occurrences in a row
 * that succeeded. A NOT_DELIVERED breaks it; off-days and vacation pauses
 * create no delivery row, so they neither break nor extend the streak — a
 * deliberate choice (pausing shouldn't be punished). Explained in the README.
 */
export async function computeStreak(customerId: string): Promise<number> {
  const acted = await prisma.delivery.findMany({
    where: { customerId, status: { in: ["DELIVERED", "NOT_DELIVERED"] } },
    orderBy: { date: "desc" },
    select: { status: true },
  });
  return streakFromStatuses(
    acted.map((a) => a.status as "DELIVERED" | "NOT_DELIVERED"),
  );
}

/** Grant any milestone the customer has reached but not yet earned. */
export async function grantStreakRewards(customerId: string) {
  const streak = await computeStreak(customerId);
  const earned: number[] = [];
  for (const m of MILESTONES) {
    if (streak < m.days) continue;
    const exists = await prisma.reward.findUnique({
      where: { customerId_milestone: { customerId, milestone: m.days } },
    });
    if (exists) continue;
    try {
      await prisma.reward.create({
        data: { customerId, milestone: m.days, benefitPaise: m.benefitPaise },
      });
    } catch {
      continue; // unique race: already granted
    }
    await applyWalletTxn({
      customerId,
      amountPaise: m.benefitPaise,
      type: "OFFER_CREDIT",
      note: `${m.days}-day streak reward`,
      idempotencyKey: `milestone:${customerId}:${m.days}`,
    });
    earned.push(m.days);
  }
  return { streak, earned };
}

export async function getStreakSummary(customerId: string) {
  const [streak, rewards] = await Promise.all([
    computeStreak(customerId),
    prisma.reward.findMany({
      where: { customerId },
      orderBy: { milestone: "asc" },
    }),
  ]);
  const next = MILESTONES.find((m) => m.days > streak) ?? null;
  return {
    streak,
    nextMilestone: next?.days ?? null,
    daysToNext: next ? next.days - streak : null,
    rewards,
  };
}

// ---------------------------------------------------------------------------
// Consumer + admin offer listings
// ---------------------------------------------------------------------------

export async function listActiveOffersForCustomer(customerId: string) {
  const today = toISTDate();
  const offers = await prisma.offer.findMany({
    where: { active: true, startDate: { lte: today }, endDate: { gte: today } },
    orderBy: { createdAt: "desc" },
  });
  const isNew = await isNewCustomer(customerId);
  const result = [];
  for (const o of offers) {
    const used = await prisma.offerRedemption.count({
      where: { offerId: o.id, customerId },
    });
    const eligible =
      used < o.usageLimitPerCustomer &&
      (o.eligibility === "ALL" || isNew);
    result.push({
      id: o.id,
      code: o.code,
      title: o.title,
      type: o.type,
      valuePaise: o.valuePaise,
      thresholdPaise: o.thresholdPaise,
      trialDays: o.trialDays,
      eligible,
      usedCount: used,
      usageLimitPerCustomer: o.usageLimitPerCustomer,
    });
  }
  return result;
}

export interface OfferInput {
  code?: string;
  title: string;
  type: OfferType;
  valuePaise?: number;
  thresholdPaise?: number;
  trialDays?: number;
  eligibility?: OfferEligibility;
  usageLimitPerCustomer?: number;
  startDate: string;
  endDate: string;
  active?: boolean;
}

export async function createOffer(input: OfferInput) {
  if (input.endDate < input.startDate) {
    throw badRequest("BAD_RANGE", "endDate must be >= startDate");
  }
  return prisma.offer.create({ data: input as Prisma.OfferCreateInput });
}

export async function updateOffer(id: string, patch: Partial<OfferInput>) {
  const existing = await prisma.offer.findUnique({ where: { id } });
  if (!existing) throw notFound("Offer not found");
  return prisma.offer.update({ where: { id }, data: patch });
}

/** Admin list with usage stats: how many customers used each offer + total discount. */
export async function listOffersWithStats() {
  const offers = await prisma.offer.findMany({ orderBy: { createdAt: "desc" } });
  const stats = await Promise.all(
    offers.map(async (o) => {
      const grouped = await prisma.offerRedemption.groupBy({
        by: ["customerId"],
        where: { offerId: o.id },
        _count: true,
      });
      const totals = await prisma.offerRedemption.aggregate({
        where: { offerId: o.id },
        _sum: { benefitPaise: true },
        _count: true,
      });
      return {
        ...o,
        customersUsed: grouped.length,
        timesUsed: totals._count,
        totalBenefitPaise: totals._sum.benefitPaise ?? 0,
      };
    }),
  );
  return stats;
}
