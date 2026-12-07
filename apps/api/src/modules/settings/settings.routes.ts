import type { FastifyInstance } from "fastify";
import { z } from "zod";
import { authenticate, requireRole } from "../../plugins/auth.js";
import { getSettings, updateSettings } from "../../lib/settings.js";

export async function settingsRoutes(app: FastifyInstance) {
  // Any signed-in user can read the cutoff/lockout to display in the app.
  app.get("/", { preHandler: authenticate }, async () => {
    return { settings: await getSettings() };
  });

  // Admin can change the 8 PM cutoff and 7 AM lockout at runtime.
  app.patch("/", { preHandler: requireRole("ADMIN") }, async (req) => {
    const patch = z
      .object({
        cutoffHour: z.number().int().min(0).max(23).optional(),
        lockoutHour: z.number().int().min(0).max(23).optional(),
      })
      .parse(req.body);
    return { settings: await updateSettings(patch) };
  });
}
