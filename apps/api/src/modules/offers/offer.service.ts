import { prisma } from "../../lib/prisma.js";
import { toISTDate } from "../../lib/time.js";

export interface RechargeBonus {
  offerId: string | null;
  bonusPaise: number;
  title: string | null;
}

/**
 * Best recharge bonus the customer is eligible for, computed on the SERVER
 * (never trusting a client-sent discount). Enforces active window, threshold,
 * eligibility and the per-customer usage limit.
 */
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
    orderBy: { valuePaise: "desc" },
  });

  for (const o of offers) {
    if (amountPaise < o.thresholdPaise) continue;

    const used = await prisma.offerRedemption.count({
      where: { offerId: o.id, customerId },
    });
    if (used >= o.usageLimitPerCustomer) continue;

    if (o.eligibility === "NEW_CUSTOMER") {
      const delivered = await prisma.delivery.count({
        where: { customerId, status: "DELIVERED" },
      });
      if (delivered > 0) continue;
    }

    return { offerId: o.id, bonusPaise: o.valuePaise, title: o.title };
  }

  return { offerId: null, bonusPaise: 0, title: null };
}
