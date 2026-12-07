import "dotenv/config";
import { z } from "zod";

/**
 * Environment is validated once at startup. If a required var is missing or
 * malformed, the process exits immediately with a readable error rather than
 * failing deep inside a request later.
 */
const EnvSchema = z.object({
  NODE_ENV: z
    .enum(["development", "test", "production"])
    .default("development"),
  PORT: z.coerce.number().int().positive().default(8080),
  HOST: z.string().default("0.0.0.0"),

  DATABASE_URL: z.string().min(1, "DATABASE_URL is required"),

  JWT_SECRET: z.string().min(16, "JWT_SECRET must be at least 16 chars"),
  MOCK_OTP: z.string().min(4).default("123456"),

  // Razorpay may be absent in local/test runs; payment routes guard on it.
  RAZORPAY_KEY_ID: z.string().optional(),
  RAZORPAY_KEY_SECRET: z.string().optional(),
  RAZORPAY_WEBHOOK_SECRET: z.string().optional(),

  // Fallback defaults only; the live values live in the Settings table.
  CUTOFF_HOUR: z.coerce.number().int().min(0).max(23).default(20),
  LOCKOUT_HOUR: z.coerce.number().int().min(0).max(23).default(7),
});

export type Env = z.infer<typeof EnvSchema>;

function loadEnv(): Env {
  const parsed = EnvSchema.safeParse(process.env);
  if (!parsed.success) {
    const issues = parsed.error.issues
      .map((i) => `  - ${i.path.join(".")}: ${i.message}`)
      .join("\n");
    // eslint-disable-next-line no-console
    console.error(`\nInvalid environment configuration:\n${issues}\n`);
    process.exit(1);
  }
  return parsed.data;
}

export const env = loadEnv();

export const isProd = env.NODE_ENV === "production";
export const isTest = env.NODE_ENV === "test";
