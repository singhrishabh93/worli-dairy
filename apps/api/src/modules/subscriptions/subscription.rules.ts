import type { Frequency } from "@prisma/client";
import {
  daysBetweenISTDates,
  istWeekday,
  type ISTDate,
} from "../../lib/time.js";

export interface SubscriptionShape {
  frequency: Frequency;
  weekdays: number[]; // 0=Sun..6=Sat, used only for WEEKLY
  startDate: ISTDate; // "YYYY-MM-DD"
}

/**
 * Whether a subscription should deliver on `date`, ignoring skips/vacations
 * (those are applied by the plan engine). Pure so it can be unit-tested.
 *
 *  - DAILY           : every day on/after start
 *  - WEEKLY          : only the chosen weekdays
 *  - ALTERNATE_DAYS  : every second day counting from the start date
 */
export function isSubscriptionOnDate(
  sub: SubscriptionShape,
  date: ISTDate,
): boolean {
  // ISO date strings compare lexicographically in calendar order.
  if (date < sub.startDate) return false;

  switch (sub.frequency) {
    case "DAILY":
      return true;
    case "WEEKLY":
      return sub.weekdays.includes(istWeekday(date));
    case "ALTERNATE_DAYS":
      return daysBetweenISTDates(date, sub.startDate) % 2 === 0;
    default:
      return false;
  }
}
