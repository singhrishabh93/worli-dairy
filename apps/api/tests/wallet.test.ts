import { describe, it, expect } from "vitest";
import { applyTrialToItems } from "../src/modules/offers/offer.service.js";

// The wallet DEDUCTION for a delivery is the sum of its line items, with any
// active milk trial applied. (No-double-charge is enforced by DB unique keys
// and verified end-to-end in the API tests.)
describe("wallet deduction amount", () => {
  const items = [
    { quantity: 2, unitPricePaise: 6000, category: "MILK" }, // 2 x ₹60
    { quantity: 1, unitPricePaise: 4000, category: "CURD" }, // 1 x ₹40
  ];

  it("charges full price with no trial", () => {
    expect(applyTrialToItems(items, null)).toEqual({
      chargedPaise: 16000,
      savingPaise: 0,
    });
  });

  it("applies the ₹1 milk trial only to milk items", () => {
    const { chargedPaise, savingPaise } = applyTrialToItems(items, 100);
    // milk: 2 x ₹1 = ₹2 (200), curd unchanged ₹40 (4000) => ₹42 charged
    expect(chargedPaise).toBe(4200);
    expect(savingPaise).toBe(11800); // ₹118 saved on milk
  });

  it("is zero for an empty delivery", () => {
    expect(applyTrialToItems([], null)).toEqual({ chargedPaise: 0, savingPaise: 0 });
  });
});
