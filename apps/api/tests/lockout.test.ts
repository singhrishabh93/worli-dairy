import { describe, it, expect } from "vitest";
import { isAfterLockout, nowIST } from "../src/lib/time.js";
import { evaluateDeliveredAction } from "../src/modules/deliveries/delivery.rules.js";

const LOCKOUT = 7; // 07:00 IST
const at = (iso: string) => new Date(iso);

describe("rider lockout (07:00 IST)", () => {
  it("before 07:00 is within the window, at/after is not", () => {
    expect(isAfterLockout(nowIST(at("2026-12-08T06:59:00+05:30")), LOCKOUT)).toBe(false);
    expect(isAfterLockout(nowIST(at("2026-12-08T07:00:00+05:30")), LOCKOUT)).toBe(true);
  });

  it("accepts an action done at 06:55 even when it syncs at 07:20", () => {
    const decision = evaluateDeliveredAction({
      deliveryDate: "2026-12-08",
      actionAt: at("2026-12-08T06:55:00+05:30"),
      receivedAt: at("2026-12-08T07:20:00+05:30"), // after lockout, but sync time doesn't matter
      lockoutHour: LOCKOUT,
    });
    expect(decision).toEqual({ ok: true, code: "OK" });
  });

  it("rejects a delivery whose action time is after the lockout", () => {
    const decision = evaluateDeliveredAction({
      deliveryDate: "2026-12-08",
      actionAt: at("2026-12-08T07:05:00+05:30"),
      receivedAt: at("2026-12-08T07:06:00+05:30"),
      lockoutHour: LOCKOUT,
    });
    expect(decision.ok).toBe(false);
    expect(decision.code).toBe("AFTER_LOCKOUT");
  });

  it("rejects a future-dated action (clock ahead of the server)", () => {
    const decision = evaluateDeliveredAction({
      deliveryDate: "2026-12-08",
      actionAt: at("2026-12-08T06:55:00+05:30"),
      receivedAt: at("2026-12-08T06:50:00+05:30"), // server earlier than claim
      lockoutHour: LOCKOUT,
    });
    expect(decision.code).toBe("FUTURE_CLOCK");
  });

  it("rejects an implausibly old action (clock rolled back)", () => {
    const decision = evaluateDeliveredAction({
      deliveryDate: "2026-12-08",
      actionAt: at("2026-12-08T05:30:00+05:30"),
      receivedAt: at("2026-12-08T13:00:00+05:30"), // 7.5h later
      lockoutHour: LOCKOUT,
    });
    expect(decision.code).toBe("STALE_ACTION");
  });

  it("rejects an action whose IST day differs from the route date", () => {
    const decision = evaluateDeliveredAction({
      deliveryDate: "2026-12-08",
      actionAt: at("2026-12-07T23:30:00+05:30"), // still the 7th in IST
      receivedAt: at("2026-12-07T23:40:00+05:30"),
      lockoutHour: LOCKOUT,
    });
    expect(decision.code).toBe("WRONG_DAY");
  });
});
