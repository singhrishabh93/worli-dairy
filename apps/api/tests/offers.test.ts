import { describe, it, expect } from "vitest";
import {
  milestonesReached,
  pickRechargeBonus,
  streakFromStatuses,
  type BonusCandidate,
} from "../src/modules/offers/offer.service.js";
import { isSubscriptionOnDate } from "../src/modules/subscriptions/subscription.rules.js";

describe("recharge bonus selection (server-side)", () => {
  const bonus: BonusCandidate = {
    id: "o1",
    valuePaise: 10000, // ₹100
    thresholdPaise: 200000, // on ₹2000
    eligibility: "ALL",
    usageLimitPerCustomer: 1,
    used: 0,
  };

  it("grants the bonus when the threshold is met", () => {
    expect(pickRechargeBonus([bonus], 200000, false)).toEqual({
      offerId: "o1",
      bonusPaise: 10000,
    });
  });

  it("no bonus below the threshold", () => {
    expect(pickRechargeBonus([bonus], 150000, false)).toBeNull();
  });

  it("respects the per-customer usage limit", () => {
    expect(pickRechargeBonus([{ ...bonus, used: 1 }], 200000, false)).toBeNull();
  });

  it("enforces new-customer eligibility", () => {
    const nc = { ...bonus, eligibility: "NEW_CUSTOMER" as const };
    expect(pickRechargeBonus([nc], 200000, false)).toBeNull();
    expect(pickRechargeBonus([nc], 200000, true)).not.toBeNull();
  });

  it("picks the highest-value eligible bonus", () => {
    const small = { ...bonus, id: "small", valuePaise: 5000 };
    const big = { ...bonus, id: "big", valuePaise: 20000 };
    expect(pickRechargeBonus([small, big], 200000, false)?.offerId).toBe("big");
  });
});

describe("streak + milestones", () => {
  it("counts leading successful deliveries only", () => {
    expect(streakFromStatuses(["DELIVERED", "DELIVERED", "DELIVERED"])).toBe(3);
    expect(streakFromStatuses(["DELIVERED", "NOT_DELIVERED", "DELIVERED"])).toBe(1);
    expect(streakFromStatuses(["NOT_DELIVERED"])).toBe(0);
    expect(streakFromStatuses([])).toBe(0);
  });

  it("reaches milestones at 7 / 30 / 90", () => {
    expect(milestonesReached(6).map((m) => m.days)).toEqual([]);
    expect(milestonesReached(7).map((m) => m.days)).toEqual([7]);
    expect(milestonesReached(30).map((m) => m.days)).toEqual([7, 30]);
    expect(milestonesReached(90).map((m) => m.days)).toEqual([7, 30, 90]);
  });
});

describe("subscription frequency rules", () => {
  const base = { startDate: "2026-12-01" };

  it("DAILY delivers every day on/after start", () => {
    const s = { ...base, frequency: "DAILY" as const, weekdays: [] };
    expect(isSubscriptionOnDate(s, "2026-12-05")).toBe(true);
    expect(isSubscriptionOnDate(s, "2026-11-30")).toBe(false); // before start
  });

  it("ALTERNATE_DAYS delivers every second day from the start", () => {
    const s = { ...base, frequency: "ALTERNATE_DAYS" as const, weekdays: [] };
    expect(isSubscriptionOnDate(s, "2026-12-01")).toBe(true);
    expect(isSubscriptionOnDate(s, "2026-12-02")).toBe(false);
    expect(isSubscriptionOnDate(s, "2026-12-03")).toBe(true);
  });

  it("WEEKLY delivers only on chosen weekdays", () => {
    // 2026-12-07 is a Monday (weekday 1), 2026-12-08 a Tuesday (2).
    const s = { ...base, frequency: "WEEKLY" as const, weekdays: [1] };
    expect(isSubscriptionOnDate(s, "2026-12-07")).toBe(true);
    expect(isSubscriptionOnDate(s, "2026-12-08")).toBe(false);
  });
});
