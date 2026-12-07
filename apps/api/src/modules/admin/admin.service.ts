import { prisma } from "../../lib/prisma.js";
import { getSettings } from "../../lib/settings.js";
import { badRequest, conflict, notFound } from "../../lib/errors.js";
import {
  isDeliveryDateLocked,
  nowIST,
  tomorrowISTDate,
  toISTDate,
  type ISTDate,
} from "../../lib/time.js";
import { applyWalletTxn } from "../wallet/wallet.service.js";
import { regenerateIfEditable } from "../plan/plan.service.js";

export async function listCustomers() {
  const customers = await prisma.customer.findMany({
    include: {
      user: true,
      assignedRider: { include: { user: true } },
      subscriptions: { include: { product: true } },
    },
    orderBy: { createdAt: "asc" },
  });
  return customers.map((c) => ({
    customerId: c.id,
    name: c.user.name,
    phone: c.user.phone,
    walletBalancePaise: c.walletBalancePaise,
    addressLine: c.addressLine,
    area: c.area,
    streakCount: c.streakCount,
    assignedRider: c.assignedRider?.user.name ?? null,
    assignedRiderId: c.assignedRiderId,
    subscriptions: c.subscriptions.map((s) => ({
      id: s.id,
      product: s.product.name,
      quantity: s.quantity,
      frequency: s.frequency,
      status: s.status,
    })),
  }));
}

/** Manual wallet credit/debit — reason is mandatory and stored on the ledger. */
export async function manualWalletAdjust(
  customerId: string,
  amountPaise: number,
  reason: string,
) {
  if (!reason?.trim()) throw badRequest("REASON_REQUIRED", "A reason is required");
  if (amountPaise === 0) throw badRequest("BAD_AMOUNT", "Amount must be non-zero");
  const customer = await prisma.customer.findUnique({ where: { id: customerId } });
  if (!customer) throw notFound("Customer not found");

  const txn = await applyWalletTxn({
    customerId,
    amountPaise,
    type: amountPaise > 0 ? "MANUAL_CREDIT" : "MANUAL_DEBIT",
    note: reason.trim(),
  });
  return { transaction: txn };
}

/** Procurement/packing sheet: total units per product for a date. */
export async function getDemand(date: ISTDate) {
  await regenerateIfEditable(date); // keep an editable day's sheet current
  const items = await prisma.deliveryItem.findMany({
    where: { delivery: { date } },
    include: { product: true },
  });
  const map = new Map<
    string,
    { product: string; unitLabel: string; category: string; units: number }
  >();
  for (const i of items) {
    const row = map.get(i.productId) ?? {
      product: i.product.name,
      unitLabel: i.product.unitLabel,
      category: i.product.category,
      units: 0,
    };
    row.units += i.quantity;
    map.set(i.productId, row);
  }
  const { cutoffHour } = await getSettings();
  return {
    date,
    locked: isDeliveryDateLocked(date, nowIST(), cutoffHour),
    items: [...map.values()].sort((a, b) => a.product.localeCompare(b.product)),
  };
}

export function demandToCsv(demand: Awaited<ReturnType<typeof getDemand>>): string {
  const rows = [["product", "unit", "category", "units"]];
  for (const i of demand.items) {
    rows.push([i.product, i.unitLabel, i.category, String(i.units)]);
  }
  return rows.map((r) => r.map((c) => `"${c}"`).join(",")).join("\n");
}

export async function addRider(name: string, phone: string) {
  const existing = await prisma.user.findUnique({ where: { phone } });
  if (existing) throw conflict("PHONE_TAKEN", "A user with this phone already exists");
  const user = await prisma.user.create({
    data: { name, phone, role: "RIDER", rider: { create: {} } },
    include: { rider: true },
  });
  return { riderId: user.rider!.id, name: user.name, phone: user.phone };
}

export async function listRiders() {
  const riders = await prisma.rider.findMany({
    include: { user: true, _count: { select: { customers: true } } },
  });
  return riders.map((r) => ({
    riderId: r.id,
    name: r.user.name,
    phone: r.user.phone,
    assignedCustomers: r._count.customers,
  }));
}

export async function assignCustomerToRider(customerId: string, riderId: string) {
  const [customer, rider] = await Promise.all([
    prisma.customer.findUnique({ where: { id: customerId } }),
    prisma.rider.findUnique({ where: { id: riderId } }),
  ]);
  if (!customer) throw notFound("Customer not found");
  if (!rider) throw notFound("Rider not found");

  await prisma.customer.update({
    where: { id: customerId },
    data: { assignedRiderId: riderId },
  });
  // Reflect the new assignment on upcoming (editable) routes.
  await regenerateIfEditable(tomorrowISTDate(nowIST()));
  return { assigned: true };
}

/** Delivered / pending / not-delivered counts per rider for a date. */
export async function getDeliveryStatus(date: ISTDate) {
  const deliveries = await prisma.delivery.findMany({
    where: { date },
    include: { rider: { include: { user: true } } },
  });
  const byRider = new Map<
    string,
    { rider: string; delivered: number; pending: number; notDelivered: number }
  >();
  let totals = { delivered: 0, pending: 0, notDelivered: 0 };

  for (const d of deliveries) {
    const key = d.riderId ?? "__unassigned__";
    const row =
      byRider.get(key) ??
      {
        rider: d.rider?.user.name ?? "Unassigned",
        delivered: 0,
        pending: 0,
        notDelivered: 0,
      };
    if (d.status === "DELIVERED") {
      row.delivered += 1;
      totals.delivered += 1;
    } else if (d.status === "NOT_DELIVERED") {
      row.notDelivered += 1;
      totals.notDelivered += 1;
    } else {
      row.pending += 1;
      totals.pending += 1;
    }
    byRider.set(key, row);
  }
  return { date, totals, routes: [...byRider.values()] };
}

/** Daily revenue (delivered charges) and not-delivered rate. */
export async function getReports(date: ISTDate) {
  const deliveries = await prisma.delivery.findMany({ where: { date } });
  const total = deliveries.length;
  const delivered = deliveries.filter((d) => d.status === "DELIVERED");
  const notDelivered = deliveries.filter((d) => d.status === "NOT_DELIVERED");
  const revenuePaise = delivered.reduce((n, d) => n + d.chargedPaise, 0);
  return {
    date,
    totalStops: total,
    deliveredCount: delivered.length,
    notDeliveredCount: notDelivered.length,
    notDeliveredRate: total > 0 ? notDelivered.length / total : 0,
    revenuePaise,
  };
}

/** Convenience for the admin home: today's at-a-glance numbers. */
export async function getDashboard() {
  const today = toISTDate();
  const [status, reports, customers] = await Promise.all([
    getDeliveryStatus(today),
    getReports(today),
    prisma.customer.count(),
  ]);
  return { today, status, reports, customerCount: customers };
}
