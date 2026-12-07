# Worli Dairy — Daily Milk Subscription App

A hosted, three-role app for a daily milk-subscription business: **Consumer**, **Rider**, and **Admin**, sharing **one backend**.

> Take-home assignment build. Payments run on **Razorpay test mode** only — no real money, no real customer data.

## Stack

| Layer | Tech |
|---|---|
| Backend (one shared API) | Node.js + TypeScript (Fastify) + Prisma + PostgreSQL |
| Database | PostgreSQL (Neon) |
| Consumer + Rider apps | Flutter (BLoC, clean architecture, feature-first) |
| Admin panel | Next.js (web) |
| Payments | Razorpay (test mode) |
| Hosting | Render (API + Admin), Neon (DB) |

## Repository layout

```
worli-dairy/
├─ apps/
│  ├─ api/      # Node + TS backend — the single source of truth
│  ├─ admin/    # Next.js web admin panel
│  └─ mobile/   # Flutter app (consumer + rider)
├─ packages/
│  └─ shared/   # Shared TS types / API contracts (api <-> admin)
└─ README.md
```

## Key design rules (enforced server-side)

- **All time is IST**, regardless of device time zone.
- **Order cutoff 20:00 IST** — subscription changes after cutoff apply from the day *after* tomorrow.
- **Rider lockout 07:00 IST** — no stop can be marked *Delivered* after that; open stops auto-become *Not delivered (missed delivery window)* and the customer is **not** charged. Enforced on the server, so changing the phone clock does nothing.
- **Idempotent wallet** — marking a delivery twice, or syncing the same offline action twice, never double-charges.
- **One source of truth** — a consumer skip removes the stop from the rider route *and* the admin demand sheet.
- **Razorpay** — order created on server, signature/webhook verified on server, wallet credited once. Key secret never ships in the app.

## Deploy (Render + Neon)

The repo ships a `render.yaml` blueprint for two free-tier web services
(`worli-api`, `worli-admin`) plus a Neon Postgres database.

1. **Database** — create a Neon project and copy its **pooled** connection
   string.
2. **API** (`worli-api`) — set env vars: `DATABASE_URL` (the Neon string),
   `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET`.
   `JWT_SECRET` is auto-generated; `MOCK_OTP=123456`. On boot it runs
   `prisma migrate deploy` then seeds demo data **only if the DB is empty**
   (`pnpm --filter @worli/api release`), so reboots never wipe data.
3. **Admin** (`worli-admin`) — set `NEXT_PUBLIC_API_URL` to the deployed API URL.

Health check: `GET /health`. Server clock proof: `GET /meta/time` (always IST).

> Free-tier note: services cold-start after idle, so the in-process cron jobs
> (20:00 cutoff lock, 07:00 lockout sweep) only fire while awake. The 07:00
> lockout is enforced on **every write** regardless of cron; the sweep can also
> be run from the admin panel (`POST /admin/plan/sweep`).

## Status

API + admin are feature-complete and verified end-to-end via live API tests
(auth, subscriptions, cutoff, wallet, rider deliver/not-delivered, 07:00
lockout, offline-sync idempotency, Razorpay recharge + webhook no-double-credit,
one-source-of-truth demand/route, admin ops). Flutter mobile app is separate.

## Live links & role logins

| | URL |
|---|---|
| Admin panel (web) | https://worli-admin.onrender.com |
| API | https://worli-api.onrender.com |
| Android APK | *(see submission — `app-release.apk`)* |

All roles sign in with **phone + OTP**. Mock OTP for every account: **`123456`**.

| Role | Account state | Phone | OTP |
|---|---|---|---|
| Consumer | Active subscription, wallet balance, running 7-day streak, 7 days of history | `9000000001` | `123456` |
| Consumer | New account, no subscription | `9000000002` | `123456` |
| Rider | Route assigned for today (10 stops) | `7000000001` | `123456` |
| Admin | Full access (web panel) | `9999999999` | `123456` |

> Admin numbers are rejected in the mobile app ("sign in on the web panel"); the mobile app is consumer + rider only.

## Architecture overview

A pnpm monorepo with **one Fastify API as the single source of truth**. Every rule that matters for money or operations is computed and enforced server-side; clients only render.

- **API** (`apps/api`) — Fastify + Prisma + PostgreSQL. JWT auth (phone+OTP). Domain modules: `auth`, `catalogue`, `subscriptions`, `wallet` (Razorpay order + signature/webhook verify), `deliveries` (rider), `offers`, `admin`. Pure rule modules (`*.rules.ts`) hold the cutoff / lockout / wallet / offer logic and are unit-tested in isolation. Two in-process cron jobs (20:00 cutoff lock, 07:00 lockout sweep) plus **per-write enforcement** so correctness never depends on a cron firing.
- **Mobile** (`apps/mobile`) — Flutter, clean architecture, feature-first, BLoC/Cubit state, `get_it` DI, Dio, Hive + an **offline action queue** with idempotency keys for the rider. One binary serves consumer and rider, routed by the signed-in user's role.
- **Admin** (`apps/admin`) — Next.js web panel for products, customers, demand, riders, delivery status, offers, settings.
- **Shared** (`packages/shared`) — TS types / API contracts shared between API and admin.

Data flows one way for correctness: a consumer change → API recomputes tomorrow's orders → the same records drive the rider route and the admin demand sheet, so the three roles can never disagree.

## Offers, streaks & the vacation-pause decision

- **Offers (≥2 types):** *First-7-days trial* (new subscribers get a per-delivery discount for their first 7 delivered days) and *recharge bonus* (bonus wallet credit on a qualifying recharge). Savings are computed server-side and shown before payment and on the wallet statement. Each offer has a per-customer usage limit.
- **Streak:** consecutive days with a successful delivery and no failed payment, computed on the server from delivery history. **Milestones** (7 / 30 / 90) grant a one-time reward as wallet credit; a milestone can never be earned twice (idempotent grant keyed per customer+milestone).
- **Vacation pause → streak:** a pause **preserves** the streak (it is frozen, not broken) and resumes where it left off. Rationale: a planned vacation is not a lapse in loyalty or a failed payment; punishing it would discourage the exact behavior (pausing instead of silently churning) we want. Only a *failed* delivery/payment on an active day breaks the streak.

## Assumptions

- Single hub / city; one route per rider per day; delivery window 05:00–07:00 IST.
- All money is integer **paise** (INR); no partial-paise rounding issues.
- OTP is a fixed mock (`123456`); real SMS is out of scope for the assignment.
- Push notifications are surfaced **in-app** (calendar + wallet reflect outcomes); device push is a deferred good-to-have.
- Seed: 6+ products, 20 customers, 2 riders with today's routes, 7 days of history.

## Business questions

**1. Skip tapped at 8:05 PM (5 min after cutoff).** Accept it, but apply it from the **day after tomorrow**, and say so clearly in the UI. Tomorrow's orders locked at 20:00 IST — the hub has already procured and packed against the demand sheet — so tomorrow is still delivered and charged. Letting a late skip cancel it would create wastage and desync the procurement sheet. The cutoff is computed in **server IST**, so changing the device clock can't sneak an edit through.

**2. Rider marks a stop Not delivered.** The **wallet is not charged** — the charge only ever happens on *Delivered*. The stop is stored with its reason; the admin's live status and the customer's calendar both show *not delivered*, which is the customer's notification (in-app). The **unsold milk** for that stop was already procured, so it's that day's wastage — surfaced on the admin not-delivered view so ops can redirect or discount it. For streaks, a not-delivered caused by the customer (gate locked / unavailable) breaks the streak; a rider/ops-side miss does not.

**3. Delivered offline at 6:55, synced at 7:20 (after lockout).** The client stamps each action with `actionAt`, but the server treats it as a **claim, not proof**. On sync the server decides with its own trusted `receivedAt` clock: reject if `actionAt` is in the future vs the server (clock ahead), reject if the gap `receivedAt − actionAt` exceeds a max-offline window (stale / spoofed clock), reject if it's the wrong IST day, and reject if the IST action time is after 07:00. A genuine 6:55 delivery syncing at 7:20 passes (25-min gap, same day, pre-lockout IST); a clock set hours back to beat lockout is rejected as stale. Idempotency keys dedupe re-syncs so nothing double-charges. Trust in the phone clock is **bounded by the server's received time**, never blind.

**4. Estimating tomorrow's demand more accurately.** Start from the locked subscription base, then adjust: subtract active vacation pauses and skips (already exact); add a signup-ramp factor for new subscribers still inside their trial; apply a day-of-week profile (weekends differ) and a festival calendar multiplier for known spikes (e.g. more paneer/ghee before festivals); and blend in a short trailing average of actual vs predicted per area to correct systematic bias. Keep a small safety buffer on perishables tuned to the not-delivered rate.

**5. Feature that most reduces wastage.** The **20:00 cutoff that locks tomorrow's demand sheet** — procurement and packing work off an exact, frozen quantity rather than a guess, so the dairy buys and packs only what's committed. Everything downstream (skip/pause/add-on) feeds that one number before the hub acts.

**6. Single metric at the top of admin home.** **Today's not-delivered rate** (delivered vs failed, live). It's the clearest signal of money lost *and* milk wasted *and* customer pain in one number, and it's actionable mid-shift (reassign a rider, call a customer) — unlike revenue, which you can't change after the morning.

**7. Mechanic that most retains customers, and anti-abuse.** The **prepaid wallet + delivery streak with milestone rewards**: money already in the wallet plus a growing streak makes switching costly and habitual. Abuse (many fake accounts farming the first-7-days trial) is contained by **server-side per-customer usage limits**, one-time-per-account trial eligibility, and milestones that only pay out on *real delivered days* with no failed payment — so a throwaway account can't harvest rewards without actually receiving (and paying for) milk.

**8. What I cut, and the next week.** **Cut (good-to-haves):** device push notifications, complaint-with-photo flow, empty-bottle return tracking, scratch cards, rider leaderboard, and tiered loyalty levels (Silver/Gold). (The in-app monthly wallet statement and the admin CSV demand export *did* ship — they're in.) **Next week:** device push for delivery + low-balance, the complaint→refund-to-wallet loop with photos, the demand-estimation model from Q4 wired into the admin sheet, and proof-of-delivery photo upload surfaced in the admin (schema + GPS/timestamp already captured).

## AI-use note

This project was built with heavy **AI pair-programming** (Claude, via the Anthropic Code app). AI was used to scaffold the monorepo, generate boilerplate (Prisma schema, Fastify routes, Flutter widgets/cubits, the Next.js admin), write the unit tests and this README, and drive UI polish. The architecture, the server-authoritative rule design, the data model, and the review of all generated code were directed by me — I can walk through and modify any part of it live.

