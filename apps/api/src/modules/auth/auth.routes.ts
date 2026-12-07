import type { FastifyInstance } from "fastify";
import { z } from "zod";
import { isProd, env } from "../../config/env.js";
import { authenticate, type AuthUser } from "../../plugins/auth.js";
import { notFound } from "../../lib/errors.js";
import {
  assertOtp,
  getUserById,
  loginWithPhone,
  toPublicUser,
} from "./auth.service.js";

const phoneSchema = z
  .string()
  .trim()
  .regex(/^\+?\d{10,15}$/, "Enter a valid phone number");

export async function authRoutes(app: FastifyInstance) {
  // Request an OTP. With a fixed mock OTP this is a no-op that, in non-prod,
  // echoes the code back to make reviewer testing frictionless.
  app.post("/request-otp", async (req) => {
    const { phone } = z.object({ phone: phoneSchema }).parse(req.body);
    return {
      sent: true,
      phone,
      ...(isProd ? {} : { devOtp: env.MOCK_OTP }),
    };
  });

  // Verify OTP -> issue JWT. Unknown phone => new consumer account.
  app.post("/verify-otp", async (req) => {
    const { phone, otp, name } = z
      .object({ phone: phoneSchema, otp: z.string(), name: z.string().optional() })
      .parse(req.body);

    assertOtp(otp);
    const user = await loginWithPhone({ phone, name });

    const payload: AuthUser = {
      sub: user.id,
      role: user.role,
      customerId: user.customer?.id ?? null,
      riderId: user.rider?.id ?? null,
    };
    const token = app.jwt.sign(payload, { expiresIn: "30d" });

    return { token, user: toPublicUser(user) };
  });

  // Current user.
  app.get("/me", { preHandler: authenticate }, async (req) => {
    const user = await getUserById(req.user.sub);
    if (!user) throw notFound("User not found");
    return { user: toPublicUser(user) };
  });
}
