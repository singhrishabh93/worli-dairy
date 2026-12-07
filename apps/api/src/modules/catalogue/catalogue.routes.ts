import type { FastifyInstance } from "fastify";
import { z } from "zod";
import { prisma } from "../../lib/prisma.js";
import { authenticate, requireRole } from "../../plugins/auth.js";
import { notFound } from "../../lib/errors.js";

const categories = [
  "MILK",
  "CURD",
  "PANEER",
  "GHEE",
  "BUTTER",
  "OTHER",
] as const;

const productInput = z.object({
  name: z.string().min(1),
  unitLabel: z.string().min(1),
  pricePaise: z.number().int().positive(),
  category: z.enum(categories).default("OTHER"),
  active: z.boolean().default(true),
});

export async function catalogueRoutes(app: FastifyInstance) {
  // List products. Any signed-in user; admins can include inactive ones.
  app.get("/products", { preHandler: authenticate }, async (req) => {
    const { includeInactive } = z
      .object({ includeInactive: z.coerce.boolean().default(false) })
      .parse(req.query);
    const isAdmin = req.user.role === "ADMIN";
    const where = isAdmin && includeInactive ? {} : { active: true };
    const products = await prisma.product.findMany({
      where,
      orderBy: [{ category: "asc" }, { name: "asc" }],
    });
    return { products };
  });

  // --- Admin product management ---
  app.post(
    "/products",
    { preHandler: requireRole("ADMIN") },
    async (req, reply) => {
      const data = productInput.parse(req.body);
      const product = await prisma.product.create({ data });
      return reply.code(201).send({ product });
    },
  );

  app.patch(
    "/products/:id",
    { preHandler: requireRole("ADMIN") },
    async (req) => {
      const { id } = z.object({ id: z.string() }).parse(req.params);
      const patch = productInput.partial().parse(req.body);
      const existing = await prisma.product.findUnique({ where: { id } });
      if (!existing) throw notFound("Product not found");
      const product = await prisma.product.update({ where: { id }, data: patch });
      return { product };
    },
  );
}
