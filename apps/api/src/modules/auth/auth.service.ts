import type { Prisma } from "@prisma/client";
import { prisma } from "../../lib/prisma.js";
import { env } from "../../config/env.js";
import { unauthorized } from "../../lib/errors.js";

export type UserWithRelations = Prisma.UserGetPayload<{
  include: { customer: true; rider: true };
}>;

const include = { customer: true, rider: true } as const;

function makeReferralCode(name: string): string {
  const base = name.replace(/[^a-zA-Z]/g, "").slice(0, 4).toUpperCase() || "WRLI";
  const rand = Math.random().toString(36).slice(2, 6).toUpperCase();
  return `${base}${rand}`;
}

/** Validate the fixed mock OTP. (A real build would verify a sent code.) */
export function assertOtp(otp: string): void {
  if (otp !== env.MOCK_OTP) {
    throw unauthorized("Incorrect OTP");
  }
}

/**
 * Sign-in by phone. An unknown phone creates a brand-new CONSUMER account with
 * an empty profile and no subscription — exactly the "new account" test case.
 * Known phones (consumers, seeded riders, seeded admin) are returned as-is.
 */
export async function loginWithPhone(params: {
  phone: string;
  name?: string;
}): Promise<UserWithRelations> {
  const existing = await prisma.user.findUnique({
    where: { phone: params.phone },
    include,
  });
  if (existing) return existing;

  const name = params.name?.trim() || "New Customer";
  return prisma.user.create({
    data: {
      phone: params.phone,
      name,
      role: "CONSUMER",
      customer: {
        create: {
          addressLine: "",
          referralCode: makeReferralCode(name),
        },
      },
    },
    include,
  });
}

export async function getUserById(
  id: string,
): Promise<UserWithRelations | null> {
  return prisma.user.findUnique({ where: { id }, include });
}

/** Shape returned to clients — no internal fields. */
export function toPublicUser(u: UserWithRelations) {
  return {
    id: u.id,
    phone: u.phone,
    name: u.name,
    role: u.role,
    customerId: u.customer?.id ?? null,
    riderId: u.rider?.id ?? null,
    walletBalancePaise: u.customer?.walletBalancePaise ?? null,
    referralCode: u.customer?.referralCode ?? null,
  };
}
