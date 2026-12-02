/**
 * Global error handler — Last middleware in the chain.
 *
 * Catches:
 *   - ApiError (our custom errors)
 *   - ZodError (validation errors)
 *   - Unknown errors (500 fallback)
 *
 * Always returns JSON:
 *   { success: false, error: "...", details?: {...} }
 */
import { Request, Response, NextFunction } from 'express';
import { ZodError } from 'zod';
import { ApiError } from '../utils/apiError';
import { env } from '../config/env';

export function errorHandler(
  err: Error,
  _req: Request,
  res: Response,
  _next: NextFunction
): void {
  // 1. Known API errors
  if (err instanceof ApiError) {
    res.status(err.statusCode).json({
      success: false,
      error: err.message,
      ...(err.details ? { details: err.details } : {}),
    });
    return;
  }

  // 2. Zod validation errors
  if (err instanceof ZodError) {
    const fields: Record<string, string> = {};
    for (const issue of err.issues) {
      const key = issue.path.join('.');
      fields[key] = issue.message;
    }
    res.status(400).json({
      success: false,
      error: 'Validation failed',
      details: { fields },
    });
    return;
  }

  // 3. PostgreSQL unique violation
  const pgErr = err as Error & { code?: string; constraint?: string };
  if (pgErr.code === '23505') {
    res.status(409).json({
      success: false,
      error: 'Duplicate value',
      details: { constraint: pgErr.constraint },
    });
    return;
  }

  // 4. Unknown error → 500
  console.error('Unhandled error:', err);

  res.status(500).json({
    success: false,
    error:
      env.nodeEnv === 'production'
        ? 'Internal server error'
        : err.message || 'Unknown error',
    ...(env.nodeEnv !== 'production' && err.stack ? { stack: err.stack } : {}),
  });
}

export function notFoundHandler(_req: Request, res: Response): void {
  res.status(404).json({
    success: false,
    error: 'Route not found',
  });
}
