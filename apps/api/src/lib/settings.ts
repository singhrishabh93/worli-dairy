import { prisma } from "./prisma.js";
import { env } from "../config/env.js";

export interface AppSettings {
  cutoffHour: number;
  lockoutHour: number;
  timezone: string;
}

// Settings change rarely (admin action) but are read on most requests, so we
// cache the single row in memory and invalidate explicitly on update.
let cache: AppSettings | null = null;

/** Read the settings row, creating it from env defaults on first run. */
export async function getSettings(): Promise<AppSettings> {
  if (cache) return cache;
  const row = await prisma.settings.upsert({
    where: { id: 1 },
    create: {
      id: 1,
      cutoffHour: env.CUTOFF_HOUR,
      lockoutHour: env.LOCKOUT_HOUR,
      timezone: "Asia/Kolkata",
    },
    update: {},
  });
  cache = {
    cutoffHour: row.cutoffHour,
    lockoutHour: row.lockoutHour,
    timezone: row.timezone,
  };
  return cache;
}

export async function updateSettings(
  patch: Partial<Pick<AppSettings, "cutoffHour" | "lockoutHour">>,
): Promise<AppSettings> {
  const row = await prisma.settings.upsert({
    where: { id: 1 },
    create: {
      id: 1,
      cutoffHour: patch.cutoffHour ?? env.CUTOFF_HOUR,
      lockoutHour: patch.lockoutHour ?? env.LOCKOUT_HOUR,
      timezone: "Asia/Kolkata",
    },
    update: patch,
  });
  cache = {
    cutoffHour: row.cutoffHour,
    lockoutHour: row.lockoutHour,
    timezone: row.timezone,
  };
  return cache;
}

/** For tests: drop the cache so the next read hits the DB. */
export function clearSettingsCache() {
  cache = null;
}
