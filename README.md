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

<!-- TODO: architecture overview, assumptions, business-question answers, AI-use note, role logins table -->

