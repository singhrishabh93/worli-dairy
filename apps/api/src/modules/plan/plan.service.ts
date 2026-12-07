import { prisma } from "../../lib/prisma.js";
import { getSettings } from "../../lib/settings.js";
import {
  isDeliveryDateLocked,
  nowIST,
  type ISTDate,
} from "../../lib/time.js";
import { isSubscriptionOnDate } from "../subscriptions/subscription.rules.js";

interface DesiredItem {
  productId: string;
  quantity: number;
  unitPricePaise: number;
  isAddon: boolean;
}

export interface PlanGenerationResult {
  date: ISTDate;
  stops: number;
  totalUnits: number;
}

/**
 * (Re)materialise the delivery plan for one date — the authoritative set of
 * stops that the rider route, the admin demand sheet and wallet charges all
 * read from.
 *
 * Rules:
 *  - A PENDING delivery is rebuilt from current subscriptions/skips/vacations/
 *    addons, so a skip made before cutoff really removes the stop everywhere.
 *  - A delivery that has already been acted on (DELIVERED / NOT_DELIVERED) is
 *    never modified — the rider's work and any charge are preserved.
 *  - Products that are inactive are excluded.
 *
 * This function is safe to call repeatedly (idempotent for a given state).
 */
export async function generatePlanForDate(
  date: ISTDate,
): Promise<PlanGenerationResult> {
  const customers = await prisma.customer.findMany({
    include: {
      subscriptions: {
        where: { status: "ACTIVE" },
        include: {
          product: true,
          skips: { where: { date } },
        },
      },
      vacations: {
        where: { fromDate: { lte: date }, toDate: { gte: date } },
      },
      addons: { where: { date }, include: { product: true } },
    },
  });

  let stops = 0;
  let totalUnits = 0;

  for (const customer of customers) {
    const onVacation = customer.vacations.length > 0;
    const items: DesiredItem[] = [];

    if (!onVacation) {
      for (const sub of customer.subscriptions) {
        if (!sub.product.active) continue;
        if (sub.skips.length > 0) continue; // skipped this date
        if (!isSubscriptionOnDate(sub, date)) continue;
        items.push({
          productId: sub.productId,
          quantity: sub.quantity,
          unitPricePaise: sub.product.pricePaise,
          isAddon: false,
        });
      }
    }

    // One-time add-ons apply to the specific date regardless of vacation.
    for (const addon of customer.addons) {
      if (!addon.product.active) continue;
      items.push({
        productId: addon.productId,
        quantity: addon.quantity,
        unitPricePaise: addon.product.pricePaise,
        isAddon: true,
      });
    }

    const existing = await prisma.delivery.findUnique({
      where: { date_customerId: { date, customerId: customer.id } },
      select: { id: true, status: true },
    });

    // Already acted on: leave it exactly as the rider left it.
    if (existing && existing.status !== "PENDING") {
      if (existing.status === "DELIVERED") {
        stops += 1;
        totalUnits += await sumUnits(existing.id);
      }
      continue;
    }

    if (items.length === 0) {
      // Nothing to deliver: drop a stale PENDING stop if present.
      if (existing) {
        await prisma.delivery.delete({ where: { id: existing.id } });
      }
      continue;
    }

    if (existing) {
      await prisma.$transaction([
        prisma.deliveryItem.deleteMany({ where: { deliveryId: existing.id } }),
        prisma.delivery.update({
          where: { id: existing.id },
          data: {
            riderId: customer.assignedRiderId,
            items: { create: items },
          },
        }),
      ]);
    } else {
      await prisma.delivery.create({
        data: {
          date,
          customerId: customer.id,
          riderId: customer.assignedRiderId,
          items: { create: items },
        },
      });
    }

    stops += 1;
    totalUnits += items.reduce((n, i) => n + i.quantity, 0);
  }

  await assignRouteSequence(date);

  return { date, stops, totalUnits };
}

async function sumUnits(deliveryId: string): Promise<number> {
  const agg = await prisma.deliveryItem.aggregate({
    where: { deliveryId },
    _sum: { quantity: true },
  });
  return agg._sum.quantity ?? 0;
}

/** Number each rider's stops for the day in a stable order. */
async function assignRouteSequence(date: ISTDate): Promise<void> {
  const deliveries = await prisma.delivery.findMany({
    where: { date },
    include: { customer: true },
  });

  const byRider = new Map<string, typeof deliveries>();
  for (const d of deliveries) {
    const key = d.riderId ?? "__unassigned__";
    const list = byRider.get(key) ?? [];
    list.push(d);
    byRider.set(key, list);
  }

  for (const list of byRider.values()) {
    list.sort((a, b) => {
      const area = (a.customer.area ?? "").localeCompare(b.customer.area ?? "");
      if (area !== 0) return area;
      return a.customer.addressLine.localeCompare(b.customer.addressLine);
    });
    for (let i = 0; i < list.length; i++) {
      const d = list[i]!;
      if (d.sequence !== i + 1) {
        await prisma.delivery.update({
          where: { id: d.id },
          data: { sequence: i + 1 },
        });
      }
    }
  }
}

/** Regenerate a date only if it is still editable (not yet locked). */
export async function regenerateIfEditable(date: ISTDate): Promise<void> {
  const { cutoffHour } = await getSettings();
  if (isDeliveryDateLocked(date, nowIST(), cutoffHour)) return;
  await generatePlanForDate(date);
}
