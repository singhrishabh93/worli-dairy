import Fastify, { type FastifyInstance } from "fastify";
import cors from "@fastify/cors";
import jwt from "@fastify/jwt";
import { env, isProd } from "./config/env.js";
import { nowIST, istDateString } from "./lib/time.js";
import { registerErrorHandler } from "./lib/errors.js";
import { authRoutes } from "./modules/auth/auth.routes.js";
import { catalogueRoutes } from "./modules/catalogue/catalogue.routes.js";
import { settingsRoutes } from "./modules/settings/settings.routes.js";
import { subscriptionRoutes } from "./modules/subscriptions/subscription.routes.js";
import { walletRoutes } from "./modules/wallet/wallet.routes.js";
import { riderRoutes } from "./modules/deliveries/delivery.routes.js";
import { paymentRoutes } from "./modules/payments/payment.routes.js";
import { offerRoutes } from "./modules/offers/offer.routes.js";
import { adminRoutes } from "./modules/admin/admin.routes.js";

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

  // Keep the raw JSON body (Razorpay webhook signatures are computed over it)
  // while still parsing JSON for every route as usual.
  app.addContentTypeParser(
    "application/json",
    { parseAs: "buffer" },
    (_req, body, done) => {
      (_req as { rawBody?: Buffer }).rawBody = body as Buffer;
      try {
        const parsed = (body as Buffer).length
          ? JSON.parse(body.toString())
          : {};
        done(null, parsed);
      } catch (err) {
        done(err as Error, undefined);
      }
    },
  );

  registerErrorHandler(app);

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

  // --- Feature modules ---
  await app.register(authRoutes, { prefix: "/auth" });
  await app.register(catalogueRoutes, { prefix: "/catalogue" });
  await app.register(settingsRoutes, { prefix: "/settings" });
  await app.register(subscriptionRoutes, { prefix: "/subscriptions" });
  await app.register(walletRoutes, { prefix: "/wallet" });
  await app.register(riderRoutes, { prefix: "/rider" });
  await app.register(paymentRoutes, { prefix: "/payments" });
  await app.register(offerRoutes, { prefix: "/offers" });
  await app.register(adminRoutes, { prefix: "/admin" });

  return app;
}
