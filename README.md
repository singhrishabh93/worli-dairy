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

## Status

Scaffolding in progress. See TODO sections below.

<!-- TODO: setup instructions, architecture overview, assumptions, business-question answers, AI-use note, role logins -->
