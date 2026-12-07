import Fastify, { type FastifyInstance } from "fastify";
import cors from "@fastify/cors";
import jwt from "@fastify/jwt";
import { env, isProd } from "./config/env.js";
import { nowIST, istDateString } from "./lib/time.js";

/**
 * Build the Fastify app. Kept separate from `main.ts` so tests can spin up an
 * in-memory instance without binding a port.
 */
export async function buildApp(): Promise<FastifyInstance> {
  const app = Fastify({
    logger: isProd
      ? true
      : { transport: { target: "pino-pretty" }, level: "info" },
    // We need the raw body for Razorpay webhook signature verification.
    // Individual routes opt in; default JSON parsing stays on elsewhere.
  });

  await app.register(cors, {
    origin: true,
    credentials: true,
  });

  await app.register(jwt, {
    secret: env.JWT_SECRET,
  });

  // --- Liveness / readiness ---
  app.get("/health", async () => ({ status: "ok" }));

  // --- Server time (IST) — handy for the apps to display and to prove the
  // server, not the device, owns the clock. ---
  app.get("/meta/time", async () => {
    const t = nowIST();
    return {
      timezone: "Asia/Kolkata",
      isoUtc: new Date().toISOString(),
      istDate: istDateString(t),
      istTime: t.format("HH:mm:ss"),
    };
  });

  // --- Feature modules get registered here as they land ---
  // await app.register(authRoutes, { prefix: "/auth" });
  // await app.register(catalogueRoutes, { prefix: "/catalogue" });
  // await app.register(subscriptionRoutes, { prefix: "/subscriptions" });
  // await app.register(walletRoutes, { prefix: "/wallet" });
  // await app.register(deliveryRoutes, { prefix: "/deliveries" });
  // await app.register(riderRoutes, { prefix: "/rider" });
  // await app.register(adminRoutes, { prefix: "/admin" });
  // await app.register(paymentRoutes, { prefix: "/payments" });

  return app;
}
