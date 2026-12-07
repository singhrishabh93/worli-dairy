import { PrismaClient } from "@prisma/client";
import { isProd } from "../config/env.js";

/**
 * A single PrismaClient per process. In dev with hot-reload we stash it on
 * globalThis so repeated reloads don't exhaust the connection pool.
 */
const globalForPrisma = globalThis as unknown as {
  prisma?: PrismaClient;
};

export const prisma =
  globalForPrisma.prisma ??
  new PrismaClient({
    log: isProd ? ["error"] : ["warn", "error"],
  });

if (!isProd) globalForPrisma.prisma = prisma;
