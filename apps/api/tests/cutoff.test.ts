import { describe, it, expect } from "vitest";
import {
  earliestEditableDeliveryDate,
  isAfterCutoff,
  isDeliveryDateLocked,
  nowIST,
} from "../src/lib/time.js";

const CUTOFF = 20; // 20:00 IST

// Helper: an instant expressed as an IST wall-clock time on 2026-12-07.
const at = (istTime: string) =>
  nowIST(new Date(`2026-12-07T${istTime}+05:30`));

describe("order cutoff (20:00 IST)", () => {
  it("is before cutoff at 10:00 IST", () => {
    expect(isAfterCutoff(at("10:00"), CUTOFF)).toBe(false);
  });

  it("is at/after cutoff at exactly 20:00 and later", () => {
    expect(isAfterCutoff(at("20:00"), CUTOFF)).toBe(true);
    expect(isAfterCutoff(at("20:05"), CUTOFF)).toBe(true);
  });

  it("before cutoff -> change applies tomorrow", () => {
    expect(earliestEditableDeliveryDate(at("10:00"), CUTOFF)).toBe("2026-12-08");
  });

  it("after cutoff -> change applies the day after tomorrow (8:05 PM case)", () => {
    expect(earliestEditableDeliveryDate(at("20:05"), CUTOFF)).toBe("2026-12-09");
  });

  it("locks tomorrow once the previous evening's cutoff passes", () => {
    // Before 20:00 on the 7th, the 8th is still open.
    expect(isDeliveryDateLocked("2026-12-08", at("19:59"), CUTOFF)).toBe(false);
    // At/after 20:00 on the 7th, the 8th is locked.
    expect(isDeliveryDateLocked("2026-12-08", at("20:00"), CUTOFF)).toBe(true);
    // The 9th is still open after the 7th's cutoff.
    expect(isDeliveryDateLocked("2026-12-09", at("20:05"), CUTOFF)).toBe(false);
  });

  it("respects a configurable cutoff hour", () => {
    expect(isAfterCutoff(at("18:30"), 18)).toBe(true);
    expect(isAfterCutoff(at("18:30"), 22)).toBe(false);
  });
});
