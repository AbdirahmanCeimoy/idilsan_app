/**
 * asyncHandler — Wraps async route handlers so errors
 * automatically reach the error middleware.
 *
 * Without this, you'd need try/catch in EVERY controller.
 *
 * Example:
 *   router.get('/users', asyncHandler(async (req, res) => {
 *     const users = await userService.list();     // if this throws,
 *     ApiResponse.ok(res, users);                 // errorHandler catches it
 *   }));
 */
import { Request, Response, NextFunction, RequestHandler } from 'express';

type AsyncRequestHandler = (
  req: Request,
  res: Response,
  next: NextFunction
) => Promise<unknown>;

export const asyncHandler =
  (fn: AsyncRequestHandler): RequestHandler =>
  (req, res, next) => {
    Promise.resolve(fn(req, res, next)).catch(next);
  };
