import cron from "node-cron";
import type { FastifyBaseLogger } from "fastify";
import { getSettings } from "../lib/settings.js";
import { nowIST, toISTDate, tomorrowISTDate } from "../lib/time.js";
import { generatePlanForDate } from "../modules/plan/plan.service.js";
import { sweepMissedWindow } from "../modules/deliveries/delivery.service.js";

/**
 * Two IST jobs run the daily lifecycle:
 *   - at the order cutoff (default 20:00) -> lock tomorrow's plan (procurement)
 *   - at the rider lockout (default 07:00) -> sweep still-pending stops to
 *     "missed delivery window" (uncharged)
 *
 * The job runs hourly on the hour and compares against the live Settings, so
 * changing the cutoff/lockout from the admin panel is picked up without code
 * changes. Everything is in Asia/Kolkata.
 */
export async function startScheduler(log: FastifyBaseLogger) {
  // Warm start: make sure today and tomorrow have a materialised plan.
  try {
    await generatePlanForDate(toISTDate());
    await generatePlanForDate(tomorrowISTDate(nowIST()));
  } catch (err) {
    log.error({ err }, "scheduler warm-start failed");
  }

  cron.schedule(
    "0 * * * *",
    async () => {
      try {
        const { cutoffHour, lockoutHour } = await getSettings();
        const hour = nowIST().hour();
        if (hour === cutoffHour) {
          const r = await generatePlanForDate(tomorrowISTDate(nowIST()));
          log.info({ r }, "cutoff: locked tomorrow's plan");
        }
        if (hour === lockoutHour) {
          const r = await sweepMissedWindow(toISTDate());
          log.info({ r }, "lockout: swept missed-window stops");
        }
      } catch (err) {
        log.error({ err }, "scheduled job failed");
      }
    },
    { timezone: "Asia/Kolkata" },
  );

  log.info("scheduler started (cutoff lock + lockout sweep, IST)");
}
