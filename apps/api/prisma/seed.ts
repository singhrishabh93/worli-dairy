/**
 * Deterministic demo seed:
 *   - 7 products, 2 riders, 20 customers, 3 offers
 *   - 7 days of delivery history (with charges + a few misses)
 *   - today's routes (assigned to riders) and tomorrow's demand
 *   - named logins for the submission table (OTP is always 123456)
 */
import { prisma } from "../src/lib/prisma.js";
import {
  fromISTDate,
  istDateString,
  nowIST,
  toISTDate,
  tomorrowISTDate,
} from "../src/lib/time.js";
import { applyWalletTxn } from "../src/modules/wallet/wallet.service.js";
import { grantStreakRewards } from "../src/modules/offers/offer.service.js";
import { generatePlanForDate } from "../src/modules/plan/plan.service.js";

const OTP = "123456";

async function reset() {
  await prisma.$executeRawUnsafe(`
    TRUNCATE TABLE
      "OfferRedemption","Reward","Offer",
      "WalletTransaction","Payment",
      "DeliveryItem","Delivery",
      "Skip","Vacation","Addon","Subscription",
      "Customer","Rider","User","Product","Settings"
    RESTART IDENTITY CASCADE;
  `);
}

async function main() {
  await reset();

  await prisma.settings.create({
    data: { id: 1, cutoffHour: 20, lockoutHour: 7, timezone: "Asia/Kolkata" },
  });

  // --- Products (prices in paise) ---
  const productSpecs = [
    { name: "Cow Milk 500 ml", unitLabel: "500 ml", pricePaise: 6000, category: "MILK" as const },
    { name: "Cow Milk 1 L", unitLabel: "1 L", pricePaise: 11000, category: "MILK" as const },
    { name: "Toned Milk 500 ml", unitLabel: "500 ml", pricePaise: 2500, category: "MILK" as const },
    { name: "Curd 400 g", unitLabel: "400 g", pricePaise: 4000, category: "CURD" as const },
    { name: "Paneer 200 g", unitLabel: "200 g", pricePaise: 9000, category: "PANEER" as const },
    { name: "Ghee 500 ml", unitLabel: "500 ml", pricePaise: 32000, category: "GHEE" as const },
    { name: "Butter 100 g", unitLabel: "100 g", pricePaise: 6000, category: "BUTTER" as const },
  ];
  const products = await Promise.all(
    productSpecs.map((p) => prisma.product.create({ data: p })),
  );
  const milk = products[0]!; // Cow Milk 500 ml
  const curd = products[3]!;

  // --- Riders ---
  const riderSpecs = [
    { name: "Ravi Rider", phone: "7000000001" },
    { name: "Suresh Rider", phone: "7000000002" },
  ];
  const riders = await Promise.all(
    riderSpecs.map((r) =>
      prisma.user.create({
        data: { name: r.name, phone: r.phone, role: "RIDER", rider: { create: {} } },
        include: { rider: true },
      }),
    ),
  );

  // --- Admin ---
  await prisma.user.create({
    data: { name: "Dairy Admin", phone: "9999999999", role: "ADMIN" },
  });

  // --- Offers ---
  await prisma.offer.createMany({
    data: [
      {
        code: "RECHARGE2000",
        title: "₹100 bonus on ₹2000 recharge",
        type: "RECHARGE_BONUS",
        valuePaise: 10000,
        thresholdPaise: 200000,
        eligibility: "ALL",
        usageLimitPerCustomer: 2,
        startDate: "2026-01-01",
        endDate: "2027-12-31",
      },
      {
        code: "FIRST7",
        title: "First 7 days of milk at ₹1 (new customers)",
        type: "SIGNUP_TRIAL",
        valuePaise: 100,
        trialDays: 7,
        eligibility: "NEW_CUSTOMER",
        usageLimitPerCustomer: 1,
        startDate: "2026-01-01",
        endDate: "2027-12-31",
      },
      {
        code: "PREPAID30",
        title: "2 free days on a 30-day prepaid plan",
        type: "PREPAID_FREE_DAYS",
        valuePaise: 2,
        thresholdPaise: 300000,
        eligibility: "ALL",
        usageLimitPerCustomer: 1,
        startDate: "2026-01-01",
        endDate: "2027-12-31",
      },
    ],
  });

  const today = toISTDate();
  const startDate = istDateString(fromISTDate(today).subtract(14, "day"));
  const pastDates = Array.from({ length: 7 }, (_, i) =>
    istDateString(fromISTDate(today).subtract(7 - i, "day")),
  ); // D-7 .. D-1

  const areas = ["Indiranagar", "Koramangala", "HSR Layout", "Jayanagar", "Whitefield"];
  const instructions = ["RING_BELL", "LEAVE_AT_DOOR", "HANG_ON_GATE", "NONE"] as const;

  interface Login {
    role: string;
    state: string;
    phone: string;
    otp: string;
  }
  const logins: Login[] = [];

  // --- Showcase consumer (active sub, balance, streak, 7 days history) ---
  const showcase = await prisma.user.create({
    data: {
      name: "Aarti Sharma",
      phone: "9000000001",
      role: "CONSUMER",
      customer: {
        create: {
          addressLine: "12, 1st Cross, Indiranagar",
          area: "Indiranagar",
          deliveryInstruction: "RING_BELL",
          referralCode: "AARTI001",
          assignedRiderId: riders[0]!.rider!.id,
        },
      },
    },
    include: { customer: true },
  });
  const showcaseCid = showcase.customer!.id;
  await prisma.subscription.createMany({
    data: [
      { customerId: showcaseCid, productId: milk.id, quantity: 2, frequency: "DAILY", startDate },
      { customerId: showcaseCid, productId: curd.id, quantity: 1, frequency: "ALTERNATE_DAYS", startDate },
    ],
  });
  await applyWalletTxn({
    customerId: showcaseCid,
    amountPaise: 200000,
    type: "RECHARGE",
    note: "Initial recharge",
    idempotencyKey: `seed-recharge:${showcaseCid}`,
  });
  // 7 clean delivered days -> streak 7
  for (const d of pastDates) {
    await seedDelivery(showcaseCid, riders[0]!.rider!.id, d, "DELIVERED", [
      { productId: milk.id, quantity: 2, unitPricePaise: milk.pricePaise },
    ]);
  }
  logins.push({ role: "Consumer", state: "Active sub, balance, 7-day streak, 7 days history", phone: "9000000001", otp: OTP });

  // --- New consumer (no subscription) ---
  await prisma.user.create({
    data: {
      name: "Rohan New",
      phone: "9000000002",
      role: "CONSUMER",
      customer: { create: { addressLine: "", referralCode: "ROHAN002" } },
    },
  });
  logins.push({ role: "Consumer", state: "New account, no subscription", phone: "9000000002", otp: OTP });

  // --- 18 more consumers with subs + history ---
  for (let i = 3; i <= 20; i++) {
    const phone = `90000000${String(i).padStart(2, "0")}`;
    const rider = riders[(i - 3) % 2]!;
    const area = areas[i % areas.length]!;
    const instr = instructions[i % instructions.length]!;
    const qty = (i % 2) + 1; // 1 or 2
    const user = await prisma.user.create({
      data: {
        name: `Customer ${i}`,
        phone,
        role: "CONSUMER",
        customer: {
          create: {
            addressLine: `${i}, ${area} Main Rd`,
            area,
            deliveryInstruction: instr,
            referralCode: `CUST${String(i).padStart(3, "0")}`,
            assignedRiderId: rider.rider!.id,
          },
        },
      },
      include: { customer: true },
    });
    const cid = user.customer!.id;
    await prisma.subscription.create({
      data: { customerId: cid, productId: milk.id, quantity: qty, frequency: "DAILY", startDate },
    });
    await applyWalletTxn({
      customerId: cid,
      amountPaise: 100000,
      type: "RECHARGE",
      note: "Initial recharge",
      idempotencyKey: `seed-recharge:${cid}`,
    });
    // History: mostly delivered, a couple miss one day for realistic stats.
    for (let k = 0; k < pastDates.length; k++) {
      const d = pastDates[k]!;
      const missed = i % 6 === 0 && k === 3; // some customers miss D-4
      await seedDelivery(
        cid,
        rider.rider!.id,
        d,
        missed ? "NOT_DELIVERED" : "DELIVERED",
        [{ productId: milk.id, quantity: qty, unitPricePaise: milk.pricePaise }],
        missed ? "CUSTOMER_UNAVAILABLE" : undefined,
      );
    }
  }

  // Grant milestone rewards earned by the seeded history.
  const consumers = await prisma.customer.findMany({ select: { id: true } });
  for (const c of consumers) await grantStreakRewards(c.id);

  // Materialise today's routes and tomorrow's demand.
  await generatePlanForDate(today);
  await generatePlanForDate(tomorrowISTDate(nowIST()));

  logins.push({ role: "Rider", state: "Route assigned for today", phone: "7000000001", otp: OTP });
  logins.push({ role: "Rider", state: "Route assigned for today", phone: "7000000002", otp: OTP });
  logins.push({ role: "Admin", state: "Full access", phone: "9999999999", otp: OTP });

  // eslint-disable-next-line no-console
  console.log("\nSeed complete. Logins (OTP always 123456):");
  // eslint-disable-next-line no-console
  console.table(logins);
}

/** Create a historical delivery (+ its wallet charge when delivered). */
async function seedDelivery(
  customerId: string,
  riderId: string,
  date: string,
  status: "DELIVERED" | "NOT_DELIVERED",
  items: { productId: string; quantity: number; unitPricePaise: number }[],
  notDeliveredReason?: "CUSTOMER_UNAVAILABLE",
) {
  const charged =
    status === "DELIVERED"
      ? items.reduce((n, i) => n + i.quantity * i.unitPricePaise, 0)
      : 0;
  const delivery = await prisma.delivery.create({
    data: {
      date,
      customerId,
      riderId,
      status,
      notDeliveredReason: status === "NOT_DELIVERED" ? notDeliveredReason : null,
      deliveredAt: new Date(`${date}T01:30:00.000Z`), // ~07:00 IST
      chargedPaise: charged,
      items: { create: items.map((i) => ({ ...i, isAddon: false })) },
    },
  });
  if (charged > 0) {
    await applyWalletTxn({
      customerId,
      amountPaise: -charged,
      type: "DELIVERY_CHARGE",
      note: `Delivery ${date}`,
      deliveryId: delivery.id,
    });
  }
}

main()
  .then(() => process.exit(0))
  .catch((e) => {
    // eslint-disable-next-line no-console
    console.error(e);
    process.exit(1);
  });
