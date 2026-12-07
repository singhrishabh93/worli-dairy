import type { Frequency, SubscriptionStatus } from "@prisma/client";
import { prisma } from "../../lib/prisma.js";
import { getSettings } from "../../lib/settings.js";
import { badRequest, conflict, notFound } from "../../lib/errors.js";
import {
  earliestEditableDeliveryDate,
  fromISTDate,
  isAfterCutoff,
  isDeliveryDateLocked,
  istDateRange,
  istDateString,
  nowIST,
  toISTDate,
  type ISTDate,
} from "../../lib/time.js";
import {
  generatePlanForDate,
  regenerateIfEditable,
} from "../plan/plan.service.js";
import { isSubscriptionOnDate } from "./subscription.rules.js";

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;

function assertDate(d: string, field = "date"): ISTDate {
  if (!DATE_RE.test(d)) throw badRequest("BAD_DATE", `${field} must be YYYY-MM-DD`);
  return d;
}

/** Explains when a change takes effect, honouring the 8 PM IST cutoff. */
export async function changeEffect() {
  const { cutoffHour } = await getSettings();
  const now = nowIST();
  const afterCutoff = isAfterCutoff(now, cutoffHour);
  const effectiveFrom = earliestEditableDeliveryDate(now, cutoffHour);
  const message = afterCutoff
    ? `It's past the ${cutoffHour}:00 IST cutoff, so this takes effect from ${effectiveFrom} (the day after tomorrow).`
    : `This takes effect from ${effectiveFrom} (tomorrow).`;
  return { effectiveFrom, afterCutoff, cutoffHour, message };
}

/** Regenerate the 2-day editable horizon so demand/route reflect the change. */
async function regenerateHorizon() {
  const { effectiveFrom } = await changeEffect();
  const second = istDateString(fromISTDate(effectiveFrom).add(1, "day"));
  await regenerateIfEditable(effectiveFrom);
  await regenerateIfEditable(second);
}

export async function listSubscriptions(customerId: string) {
  return prisma.subscription.findMany({
    where: { customerId },
    include: { product: true },
    orderBy: { createdAt: "asc" },
  });
}

export async function createSubscription(
  customerId: string,
  input: {
    productId: string;
    quantity: number;
    frequency: Frequency;
    weekdays?: number[];
    startDate?: string;
  },
) {
  const product = await prisma.product.findUnique({
    where: { id: input.productId },
  });
  if (!product || !product.active) {
    throw notFound("Product not found or inactive");
  }
  if (input.frequency === "WEEKLY" && (!input.weekdays || input.weekdays.length === 0)) {
    throw badRequest("WEEKDAYS_REQUIRED", "WEEKLY frequency needs at least one weekday (0=Sun..6=Sat)");
  }
  const startDate = input.startDate ? assertDate(input.startDate, "startDate") : toISTDate();

  const sub = await prisma.subscription.create({
    data: {
      customerId,
      productId: input.productId,
      quantity: input.quantity,
      frequency: input.frequency,
      weekdays: input.frequency === "WEEKLY" ? (input.weekdays ?? []) : [],
      startDate,
    },
    include: { product: true },
  });

  await regenerateHorizon();
  const effect = await changeEffect();
  return { subscription: sub, effect };
}

async function ownedSubscription(customerId: string, subscriptionId: string) {
  const sub = await prisma.subscription.findUnique({
    where: { id: subscriptionId },
  });
  if (!sub || sub.customerId !== customerId) throw notFound("Subscription not found");
  return sub;
}

/** Skip one date for one subscription. Rejects dates already locked by cutoff. */
export async function skipDate(
  customerId: string,
  subscriptionId: string,
  date: string,
) {
  assertDate(date);
  await ownedSubscription(customerId, subscriptionId);

  const { cutoffHour } = await getSettings();
  if (isDeliveryDateLocked(date, nowIST(), cutoffHour)) {
    const effect = await changeEffect();
    throw conflict(
      "DATE_LOCKED",
      `${date} is already locked (cutoff passed). ${effect.message}`,
    );
  }

  await prisma.skip.upsert({
    where: { subscriptionId_date: { subscriptionId, date } },
    create: { subscriptionId, date },
    update: {},
  });
  await regenerateIfEditable(date);
  return { skipped: true, date };
}

export async function unskipDate(
  customerId: string,
  subscriptionId: string,
  date: string,
) {
  assertDate(date);
  await ownedSubscription(customerId, subscriptionId);
  const { cutoffHour } = await getSettings();
  if (isDeliveryDateLocked(date, nowIST(), cutoffHour)) {
    throw conflict("DATE_LOCKED", `${date} is already locked.`);
  }
  await prisma.skip
    .delete({ where: { subscriptionId_date: { subscriptionId, date } } })
    .catch(() => undefined);
  await regenerateIfEditable(date);
  return { skipped: false, date };
}

export async function changeQuantity(
  customerId: string,
  subscriptionId: string,
  quantity: number,
) {
  if (quantity < 1) throw badRequest("BAD_QTY", "quantity must be >= 1");
  await ownedSubscription(customerId, subscriptionId);
  const sub = await prisma.subscription.update({
    where: { id: subscriptionId },
    data: { quantity },
    include: { product: true },
  });
  await regenerateHorizon();
  const effect = await changeEffect();
  return { subscription: sub, effect };
}

export async function setSubscriptionStatus(
  customerId: string,
  subscriptionId: string,
  status: SubscriptionStatus,
) {
  await ownedSubscription(customerId, subscriptionId);
  const sub = await prisma.subscription.update({
    where: { id: subscriptionId },
    data: { status },
    include: { product: true },
  });
  await regenerateHorizon();
  const effect = await changeEffect();
  return { subscription: sub, effect };
}

/** Vacation pause — no deliveries in [fromDate, toDate]. */
export async function addVacation(
  customerId: string,
  fromDate: string,
  toDate: string,
) {
  assertDate(fromDate, "fromDate");
  assertDate(toDate, "toDate");
  if (toDate < fromDate) throw badRequest("BAD_RANGE", "toDate must be >= fromDate");

  const vacation = await prisma.vacation.create({
    data: { customerId, fromDate, toDate },
  });

  // Regenerate any editable dates in range that are already materialised.
  const { cutoffHour } = await getSettings();
  for (const d of istDateRange(fromDate, toDate)) {
    if (!isDeliveryDateLocked(d, nowIST(), cutoffHour)) {
      await generatePlanForDate(d);
    }
  }
  const effect = await changeEffect();
  return { vacation, effect };
}

export async function cancelVacation(customerId: string, vacationId: string) {
  const vac = await prisma.vacation.findUnique({ where: { id: vacationId } });
  if (!vac || vac.customerId !== customerId) throw notFound("Vacation not found");
  await prisma.vacation.delete({ where: { id: vacationId } });
  const { cutoffHour } = await getSettings();
  for (const d of istDateRange(vac.fromDate, vac.toDate)) {
    if (!isDeliveryDateLocked(d, nowIST(), cutoffHour)) {
      await generatePlanForDate(d);
    }
  }
  return { cancelled: true };
}

const DELIVERY_INSTRUCTIONS = [
  "RING_BELL",
  "LEAVE_AT_DOOR",
  "HANG_ON_GATE",
  "NONE",
] as const;
type DeliveryInstruction = (typeof DELIVERY_INSTRUCTIONS)[number];

/** The caller's current delivery instruction (defaults to NONE). */
export async function getDeliveryInstruction(customerId: string) {
  const customer = await prisma.customer.findUnique({
    where: { id: customerId },
    select: { deliveryInstruction: true },
  });
  return { instruction: customer?.deliveryInstruction ?? "NONE" };
}

/** Set the caller's standing delivery instruction. Applies to future stops. */
export async function setDeliveryInstruction(
  customerId: string,
  instruction: DeliveryInstruction,
) {
  await prisma.customer.update({
    where: { id: customerId },
    data: { deliveryInstruction: instruction },
  });
  return { ok: true, instruction };
}

/** One-time add-on for a specific (editable) date. */
export async function addAddon(
  customerId: string,
  input: { productId: string; quantity: number; date: string },
) {
  assertDate(input.date);
  const product = await prisma.product.findUnique({
    where: { id: input.productId },
  });
  if (!product || !product.active) throw notFound("Product not found or inactive");

  const { cutoffHour } = await getSettings();
  if (isDeliveryDateLocked(input.date, nowIST(), cutoffHour)) {
    const effect = await changeEffect();
    throw conflict("DATE_LOCKED", `${input.date} is locked. ${effect.message}`);
  }

  const addon = await prisma.addon.create({
    data: {
      customerId,
      productId: input.productId,
      quantity: input.quantity,
      date: input.date,
    },
    include: { product: true },
  });
  await regenerateIfEditable(input.date);
  return { addon };
}

export type CalendarStatus =
  | "delivered"
  | "not_delivered"
  | "scheduled"
  | "skipped"
  | "none";

/** Per-day calendar for the consumer: delivered / not delivered / skipped / etc. */
export async function getCalendar(
  customerId: string,
  from: string,
  to: string,
): Promise<{ date: ISTDate; status: CalendarStatus }[]> {
  assertDate(from, "from");
  assertDate(to, "to");

  const [subs, vacations, deliveries, skips] = await Promise.all([
    prisma.subscription.findMany({
      where: { customerId, status: "ACTIVE" },
    }),
    prisma.vacation.findMany({
      where: { customerId, fromDate: { lte: to }, toDate: { gte: from } },
    }),
    prisma.delivery.findMany({
      where: { customerId, date: { gte: from, lte: to } },
    }),
    prisma.skip.findMany({
      where: {
        date: { gte: from, lte: to },
        subscription: { customerId },
      },
    }),
  ]);

  const deliveryByDate = new Map(deliveries.map((d) => [d.date, d]));
  const skipSet = new Set(skips.map((s) => `${s.subscriptionId}:${s.date}`));

  return istDateRange(from, to).map((date) => {
    const delivery = deliveryByDate.get(date);
    if (delivery) {
      if (delivery.status === "DELIVERED") return { date, status: "delivered" as const };
      if (delivery.status === "NOT_DELIVERED")
        return { date, status: "not_delivered" as const };
      return { date, status: "scheduled" as const };
    }
    const onVacation = vacations.some((v) => v.fromDate <= date && v.toDate >= date);
    if (onVacation) return { date, status: "skipped" as const };

    const scheduledSubs = subs.filter((s) => isSubscriptionOnDate(s, date));
    if (scheduledSubs.length === 0) return { date, status: "none" as const };
    const allSkipped = scheduledSubs.every((s) => skipSet.has(`${s.id}:${date}`));
    return { date, status: allSkipped ? ("skipped" as const) : ("scheduled" as const) };
  });
}
