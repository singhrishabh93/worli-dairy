import type { NotDeliveredReason } from "@prisma/client";
import { prisma } from "../../lib/prisma.js";
import { getSettings } from "../../lib/settings.js";
import { conflict, forbidden, notFound } from "../../lib/errors.js";
import { toISTDate, type ISTDate } from "../../lib/time.js";
import { formatPaise } from "../../lib/money.js";
import { applyWalletTxnTx } from "../wallet/wallet.service.js";
import {
  computeDeliveryChargePaise,
  grantStreakRewards,
} from "../offers/offer.service.js";
import {
  evaluateDeliveredAction,
  type DeliverDecisionCode,
} from "./delivery.rules.js";

const DECISION_MESSAGE: Record<DeliverDecisionCode, string> = {
  OK: "OK",
  FUTURE_CLOCK: "Action timestamp is in the future.",
  STALE_ACTION: "Action is too old to be accepted.",
  WRONG_DAY: "Action date does not match the route date.",
  AFTER_LOCKOUT:
    "The 07:00 IST delivery lockout has passed; this stop can no longer be marked delivered.",
};

const routeInclude = {
  customer: { include: { user: true } },
  items: { include: { product: true } },
} as const;

export async function getRoute(riderId: string, date: ISTDate) {
  const stops = await prisma.delivery.findMany({
    where: { riderId, date },
    include: routeInclude,
    orderBy: { sequence: "asc" },
  });

  return stops.map((s) => ({
    deliveryId: s.id,
    sequence: s.sequence,
    status: s.status,
    notDeliveredReason: s.notDeliveredReason,
    customer: {
      name: s.customer.user.name,
      phone: s.customer.user.phone,
      addressLine: s.customer.addressLine,
      area: s.customer.area,
      lat: s.customer.lat,
      lng: s.customer.lng,
      deliveryInstruction: s.customer.deliveryInstruction,
      deliveryNote: s.customer.deliveryNote,
    },
    items: s.items.map((i) => ({
      product: i.product.name,
      unitLabel: i.product.unitLabel,
      quantity: i.quantity,
      isAddon: i.isAddon,
    })),
  }));
}

/** Total units of each product the rider must pick up from the hub. */
export async function getLoadSummary(riderId: string, date: ISTDate) {
  const items = await prisma.deliveryItem.findMany({
    where: { delivery: { riderId, date } },
    include: { product: true },
  });
  const map = new Map<string, { product: string; unitLabel: string; units: number }>();
  for (const i of items) {
    const key = i.productId;
    const row = map.get(key) ?? {
      product: i.product.name,
      unitLabel: i.product.unitLabel,
      units: 0,
    };
    row.units += i.quantity;
    map.set(key, row);
  }
  return { date, items: [...map.values()] };
}

async function loadOwnedDelivery(riderId: string, deliveryId: string) {
  const delivery = await prisma.delivery.findUnique({
    where: { id: deliveryId },
    include: { items: { include: { product: true } } },
  });
  if (!delivery) throw notFound("Stop not found");
  if (delivery.riderId !== riderId) throw forbidden("Not your stop");
  return delivery;
}

export interface MarkDeliveredInput {
  clientActionId?: string;
  actionAt?: string; // ISO; defaults to server now (online)
  lat?: number;
  lng?: number;
  photoUrl?: string;
}

export async function markDelivered(
  riderId: string,
  deliveryId: string,
  input: MarkDeliveredInput,
) {
  const delivery = await loadOwnedDelivery(riderId, deliveryId);

  // Idempotent replay of the exact same offline action.
  if (input.clientActionId && delivery.clientActionId === input.clientActionId) {
    return { status: delivery.status, idempotent: true, chargedPaise: delivery.chargedPaise };
  }
  // Already acted on by something else — never charge twice.
  if (delivery.status !== "PENDING") {
    return { status: delivery.status, alreadyActed: true, chargedPaise: delivery.chargedPaise };
  }

  const { lockoutHour } = await getSettings();
  const receivedAt = new Date();
  const actionAt = input.actionAt ? new Date(input.actionAt) : receivedAt;

  const decision = evaluateDeliveredAction({
    deliveryDate: delivery.date,
    actionAt,
    receivedAt,
    lockoutHour,
  });
  if (!decision.ok) {
    throw conflict(decision.code, DECISION_MESSAGE[decision.code]);
  }

  // Charge is computed server-side and includes any active trial discount.
  const { chargedPaise, savingPaise } = await computeDeliveryChargePaise(
    delivery.customerId,
    delivery.date,
    delivery.items.map((i) => ({
      quantity: i.quantity,
      unitPricePaise: i.unitPricePaise,
      category: i.product.category,
    })),
  );
  const note =
    savingPaise > 0
      ? `Delivery ${delivery.date} (trial saved ${formatPaise(savingPaise)})`
      : `Delivery ${delivery.date}`;

  const updated = await prisma.$transaction(async (tx) => {
    const d = await tx.delivery.update({
      where: { id: deliveryId },
      data: {
        status: "DELIVERED",
        deliveredAt: actionAt,
        proofLat: input.lat,
        proofLng: input.lng,
        proofPhotoUrl: input.photoUrl,
        clientActionId: input.clientActionId,
        chargedPaise,
      },
    });
    await applyWalletTxnTx(tx, {
      customerId: delivery.customerId,
      amountPaise: -chargedPaise,
      type: "DELIVERY_CHARGE",
      note,
      deliveryId,
    });
    return d;
  });

  // Advance streak + grant any milestone reward reached (idempotent).
  const { streak } = await grantStreakRewards(delivery.customerId);

  return { status: updated.status, chargedPaise, savingPaise, streak };
}

export interface MarkNotDeliveredInput {
  clientActionId?: string;
  actionAt?: string;
  reason: Extract<
    NotDeliveredReason,
    "CUSTOMER_UNAVAILABLE" | "GATE_LOCKED" | "ADDRESS_NOT_FOUND"
  >;
}

export async function markNotDelivered(
  riderId: string,
  deliveryId: string,
  input: MarkNotDeliveredInput,
) {
  const delivery = await loadOwnedDelivery(riderId, deliveryId);

  if (input.clientActionId && delivery.clientActionId === input.clientActionId) {
    return { status: delivery.status, idempotent: true };
  }
  if (delivery.status !== "PENDING") {
    return { status: delivery.status, alreadyActed: true };
  }

  const actionAt = input.actionAt ? new Date(input.actionAt) : new Date();
  const updated = await prisma.delivery.update({
    where: { id: deliveryId },
    data: {
      status: "NOT_DELIVERED",
      notDeliveredReason: input.reason,
      deliveredAt: actionAt,
      clientActionId: input.clientActionId,
    },
  });
  // No charge on a non-delivery.
  return { status: updated.status };
}

export interface SyncAction {
  type: "deliver" | "not_delivered";
  deliveryId: string;
  clientActionId: string;
  actionAt?: string;
  reason?: MarkNotDeliveredInput["reason"];
  lat?: number;
  lng?: number;
  photoUrl?: string;
}

/** Process a queue of offline actions idempotently; report each one. */
export async function syncBatch(riderId: string, actions: SyncAction[]) {
  const results = [];
  for (const a of actions) {
    try {
      if (a.type === "deliver") {
        const r = await markDelivered(riderId, a.deliveryId, {
          clientActionId: a.clientActionId,
          actionAt: a.actionAt,
          lat: a.lat,
          lng: a.lng,
          photoUrl: a.photoUrl,
        });
        results.push({ clientActionId: a.clientActionId, ok: true, ...r });
      } else {
        const r = await markNotDelivered(riderId, a.deliveryId, {
          clientActionId: a.clientActionId,
          actionAt: a.actionAt,
          reason: a.reason ?? "CUSTOMER_UNAVAILABLE",
        });
        results.push({ clientActionId: a.clientActionId, ok: true, ...r });
      }
    } catch (err) {
      const e = err as { code?: string; message?: string };
      results.push({
        clientActionId: a.clientActionId,
        ok: false,
        code: e.code ?? "ERROR",
        message: e.message ?? "Failed",
      });
    }
  }
  return results;
}

/**
 * Convert every still-pending stop for `date` into "missed delivery window".
 * Runs at the 07:00 IST lockout (cron) and is idempotent. No customer is
 * charged for a missed stop.
 */
export async function sweepMissedWindow(date: ISTDate = toISTDate()) {
  const res = await prisma.delivery.updateMany({
    where: { date, status: "PENDING" },
    data: { status: "NOT_DELIVERED", notDeliveredReason: "MISSED_WINDOW" },
  });
  return { date, sweptToMissed: res.count };
}
