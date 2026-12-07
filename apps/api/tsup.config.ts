import { defineConfig } from "tsup";

export default defineConfig({
  entry: ["src/main.ts"],
  format: ["esm"],
  target: "node20",
  outDir: "dist",
  clean: true,
  sourcemap: true,
  minify: false,
  // Keep deps external (Prisma client, fastify, etc. are resolved at runtime).
  skipNodeModulesBundle: true,
});
