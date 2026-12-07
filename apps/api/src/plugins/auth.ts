import type { FastifyReply, FastifyRequest, preHandlerHookHandler } from "fastify";
import type { Role } from "@prisma/client";
import { forbidden, unauthorized } from "../lib/errors.js";

export interface AuthUser {
  sub: string; // userId
  role: Role;
  customerId?: string | null;
  riderId?: string | null;
}

// Tell @fastify/jwt what our token payload looks like.
declare module "@fastify/jwt" {
  interface FastifyJWT {
    payload: AuthUser;
    user: AuthUser;
  }
}

/** preHandler that requires a valid token (any role). */
export const authenticate: preHandlerHookHandler = async (
  req: FastifyRequest,
  _reply: FastifyReply,
) => {
  try {
    await req.jwtVerify();
  } catch {
    throw unauthorized("Missing or invalid token");
  }
};

/** preHandler factory that requires the token's role to be one of `roles`. */
export function requireRole(...roles: Role[]): preHandlerHookHandler {
  return async (req: FastifyRequest, _reply: FastifyReply) => {
    try {
      await req.jwtVerify();
    } catch {
      throw unauthorized("Missing or invalid token");
    }
    if (!roles.includes(req.user.role)) {
      throw forbidden(`Requires role: ${roles.join(" or ")}`);
    }
  };
}
