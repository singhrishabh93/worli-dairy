import dayjs, { type Dayjs } from "dayjs";
import utc from "dayjs/plugin/utc.js";
import timezone from "dayjs/plugin/timezone.js";
import isSameOrAfter from "dayjs/plugin/isSameOrAfter.js";

dayjs.extend(utc);
dayjs.extend(timezone);
dayjs.extend(isSameOrAfter);

/**
 * All business time runs on IST, no matter what time zone the device or the
 * server is in. Every function here takes an explicit `now` so it is pure and
 * unit-testable, and so route handlers can never accidentally trust a client
 * clock — the server passes its own `new Date()`.
 */
export const IST_TZ = "Asia/Kolkata";

/** A date on the IST calendar, formatted YYYY-MM-DD (no time, no zone). */
export type ISTDate = string;

/** Current instant expressed in IST. Pass a Date to pin it (tests, webhooks). */
export function nowIST(now: Date = new Date()): Dayjs {
  return dayjs(now).tz(IST_TZ);
}

/** The IST calendar date (YYYY-MM-DD) for an instant. */
export function istDateString(d: Dayjs): ISTDate {
  return d.format("YYYY-MM-DD");
}

/** The IST calendar date (YYYY-MM-DD) for a raw instant. */
export function toISTDate(now: Date = new Date()): ISTDate {
  return istDateString(nowIST(now));
}

/** The cutoff instant (e.g. 20:00:00 IST) on the IST day containing `ref`. */
function cutoffInstant(ref: Dayjs, cutoffHour: number): Dayjs {
  return ref.startOf("day").hour(cutoffHour);
}

/**
 * Is `now` at or past today's order cutoff (default 20:00 IST)?
 * At exactly the cutoff instant, tomorrow is already locked, so this is true.
 */
export function isAfterCutoff(now: Dayjs, cutoffHour: number): boolean {
  return now.isSameOrAfter(cutoffInstant(now, cutoffHour));
}

/**
 * The earliest delivery date a subscription change made `now` can affect.
 *
 *  - Before cutoff  -> tomorrow (tomorrow's order is still open).
 *  - At/after cutoff -> day after tomorrow (tomorrow is already locked).
 *
 * This is the single rule behind "changes after 8 PM apply from the day after
 * tomorrow", and the string the consumer app shows the customer.
 */
export function earliestEditableDeliveryDate(
  now: Dayjs,
  cutoffHour: number,
): ISTDate {
  const offsetDays = isAfterCutoff(now, cutoffHour) ? 2 : 1;
  return istDateString(now.add(offsetDays, "day"));
}

/** Tomorrow's IST date — the day the dairy procures/packs for. */
export function tomorrowISTDate(now: Dayjs): ISTDate {
  return istDateString(now.add(1, "day"));
}

/**
 * Is `now` at or past the rider delivery lockout (default 07:00 IST)?
 * After this, no stop may be marked Delivered; open stops become
 * "missed delivery window" and the customer is not charged.
 */
export function isAfterLockout(now: Dayjs, lockoutHour: number): boolean {
  const lockout = now.startOf("day").hour(lockoutHour);
  return now.isSameOrAfter(lockout);
}

/**
 * Decide whether a delivery action is accepted, using the moment the ACTION
 * happened (server-stamped or verified), never the sync time and never the
 * phone clock. An action performed before 07:00 IST is valid even if it syncs
 * at 07:20; an action performed at/after 07:00 is rejected.
 */
export function isDeliveryActionWithinWindow(
  actionAt: Dayjs,
  lockoutHour: number,
): boolean {
  return !isAfterLockout(actionAt, lockoutHour);
}

// --- Calendar-date helpers (operate on IST "YYYY-MM-DD" strings) ---

/** Parse an IST date string to the instant of its 00:00 IST. */
export function fromISTDate(date: ISTDate): Dayjs {
  return dayjs.tz(date, IST_TZ);
}

/** The cutoff instant that locks deliveries for date D: (D-1) at cutoffHour IST. */
export function cutoffForDeliveryDate(date: ISTDate, cutoffHour: number): Dayjs {
  return fromISTDate(date)
    .subtract(1, "day")
    .hour(cutoffHour)
    .minute(0)
    .second(0)
    .millisecond(0);
}

/**
 * Is delivery date D already locked as of `now`? True once the previous
 * evening's cutoff has passed — consumer changes can no longer affect D.
 */
export function isDeliveryDateLocked(
  date: ISTDate,
  now: Dayjs,
  cutoffHour: number,
): boolean {
  return now.isSameOrAfter(cutoffForDeliveryDate(date, cutoffHour));
}

/** IST weekday for a date: 0=Sun .. 6=Sat (matches Subscription.weekdays). */
export function istWeekday(date: ISTDate): number {
  return fromISTDate(date).day();
}

/** Whole-day difference a - b (both IST date strings). */
export function daysBetweenISTDates(a: ISTDate, b: ISTDate): number {
  return fromISTDate(a).diff(fromISTDate(b), "day");
}

/** Inclusive list of IST dates from `from` to `to`. */
export function istDateRange(from: ISTDate, to: ISTDate): ISTDate[] {
  const span = daysBetweenISTDates(to, from);
  const out: ISTDate[] = [];
  const start = fromISTDate(from);
  for (let i = 0; i <= span && i <= 400; i++) {
    out.push(istDateString(start.add(i, "day")));
  }
  return out;
}
