import {
  isAfterLockout,
  istDateString,
  nowIST,
  type ISTDate,
} from "../../lib/time.js";

/** A clock can't be trusted blindly, so an action is bounded by these. */
export const CLOCK_SKEW_MS = 2 * 60 * 1000; // tolerate 2 min of future skew
export const MAX_OFFLINE_MS = 6 * 60 * 60 * 1000; // plausible offline age: 6 h

export type DeliverDecisionCode =
  | "OK"
  | "FUTURE_CLOCK" // claimed action time is in the future -> tampering
  | "STALE_ACTION" // claimed far older than receipt -> clock rolled back
  | "WRONG_DAY" // action's IST day != the route date
  | "AFTER_LOCKOUT"; // valid, but past 07:00 IST -> cannot be delivered

export interface DeliverDecision {
  ok: boolean;
  code: DeliverDecisionCode;
}

/**
 * Decide whether a "Delivered" action may be accepted, using the moment the
 * action happened — never the sync time, never the device clock taken on faith.
 *
 * The device supplies `actionAt`; the server supplies `receivedAt` (its own
 * clock). We accept only when the action is:
 *   - not in the future vs. the server (beyond small skew),
 *   - not implausibly old (a clock rolled back days fails here),
 *   - on the same IST day as the route, and
 *   - before the 07:00 IST lockout.
 *
 * So an action genuinely taken at 06:55 and synced at 07:20 is accepted (its
 * actionAt is within the window and the 25-min gap is plausible), while a phone
 * whose clock is set back to fake an on-time delivery is rejected.
 */
export function evaluateDeliveredAction(params: {
  deliveryDate: ISTDate;
  actionAt: Date;
  receivedAt: Date;
  lockoutHour: number;
}): DeliverDecision {
  const { deliveryDate, actionAt, receivedAt, lockoutHour } = params;

  if (actionAt.getTime() > receivedAt.getTime() + CLOCK_SKEW_MS) {
    return { ok: false, code: "FUTURE_CLOCK" };
  }
  if (receivedAt.getTime() - actionAt.getTime() > MAX_OFFLINE_MS) {
    return { ok: false, code: "STALE_ACTION" };
  }
  const actionIST = nowIST(actionAt);
  if (istDateString(actionIST) !== deliveryDate) {
    return { ok: false, code: "WRONG_DAY" };
  }
  if (isAfterLockout(actionIST, lockoutHour)) {
    return { ok: false, code: "AFTER_LOCKOUT" };
  }
  return { ok: true, code: "OK" };
}
