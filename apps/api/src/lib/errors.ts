import type { FastifyInstance, FastifyReply, FastifyRequest } from "fastify";
import { ZodError } from "zod";

/** A domain error with an HTTP status and a stable machine-readable code. */
export class AppError extends Error {
  constructor(
    public statusCode: number,
    public code: string,
    message: string,
    public details?: unknown,
  ) {
    super(message);
    this.name = "AppError";
  }
}

export const badRequest = (code: string, msg: string, details?: unknown) =>
  new AppError(400, code, msg, details);
export const unauthorized = (msg = "Unauthorized") =>
  new AppError(401, "UNAUTHORIZED", msg);
export const forbidden = (msg = "Forbidden") =>
  new AppError(403, "FORBIDDEN", msg);
export const notFound = (msg = "Not found") =>
  new AppError(404, "NOT_FOUND", msg);
export const conflict = (code: string, msg: string) =>
  new AppError(409, code, msg);

/** Central error handler: turns AppError / ZodError into clean JSON. */
export function registerErrorHandler(app: FastifyInstance) {
  app.setErrorHandler(
    (err: unknown, _req: FastifyRequest, reply: FastifyReply) => {
      if (err instanceof AppError) {
        return reply
          .code(err.statusCode)
          .send({ error: err.code, message: err.message, details: err.details });
      }
      if (err instanceof ZodError) {
        return reply.code(400).send({
          error: "VALIDATION_ERROR",
          message: "Invalid request",
          details: err.issues.map((i) => ({
            path: i.path.join("."),
            message: i.message,
          })),
        });
      }
      // Fastify's own errors (e.g. JWT) carry a statusCode.
      const anyErr = err as { statusCode?: number; message?: string };
      if (anyErr?.statusCode && anyErr.statusCode < 500) {
        return reply
          .code(anyErr.statusCode)
          .send({ error: "ERROR", message: anyErr.message ?? "Error" });
      }
      app.log.error(err);
      return reply
        .code(500)
        .send({ error: "INTERNAL", message: "Something went wrong" });
    },
  );
}
