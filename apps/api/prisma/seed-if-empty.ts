/**
 * Deploy-safe seed: seeds demo data ONLY when the database is empty.
 *
 * Runs on every boot (free hosts cold-start often), so it must never wipe a
 * database that already has data. If any Product rows exist we assume the DB is
 * seeded and exit cleanly; otherwise we delegate to the full `seed.ts`.
 */
import { prisma } from "../src/lib/prisma.js";

const count = await prisma.product.count().catch(() => 0);

if (count > 0) {
  // eslint-disable-next-line no-console
  console.log(`[seed-if-empty] DB already has ${count} products — skipping seed.`);
  process.exit(0);
}

// eslint-disable-next-line no-console
console.log("[seed-if-empty] empty DB — running full seed…");
// seed.ts runs its main() on import and calls process.exit itself.
await import("./seed.js");
