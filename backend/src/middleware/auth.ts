/**
 * Auth middleware — Protects routes.
 *
 * Reads: Authorization: Bearer <token>
 * On success, attaches req.user = { id, phone, role }
 *
 * Usage:
 *   router.get('/me', authenticate, controller.me);
 *   router.post('/products', authenticate, requireRole('vendor'), controller.create);
 */
import { Request, Response, NextFunction } from 'express';
import { verifyAccessToken, JwtPayload } from '../utils/jwt';
import { ApiError } from '../utils/apiError';
import { UserRole } from '../types/database';

// Extend Express Request to include user
declare global {
  // eslint-disable-next-line @typescript-eslint/no-namespace
  namespace Express {
    interface Request {
      user?: {
        id: string;
        phone: string;
        role: UserRole;
      };
    }
  }
}

export function authenticate(
  req: Request,
  _res: Response,
  next: NextFunction
): void {
  try {
    const header = req.headers.authorization;
    if (!header || !header.startsWith('Bearer ')) {
      throw ApiError.unauthorized('Missing or invalid Authorization header');
    }

    const token = header.substring(7);
    const payload: JwtPayload = verifyAccessToken(token);

    req.user = {
      id: payload.sub,
      phone: payload.phone,
      role: payload.role,
    };

    next();
  } catch (err) {
    const error = err as Error;
    if (error.name === 'TokenExpiredError') {
      next(ApiError.unauthorized('Token expired'));
      return;
    }
    if (error.name === 'JsonWebTokenError') {
      next(ApiError.unauthorized('Invalid token'));
      return;
    }
    next(err);
  }
}

/**
 * Like `authenticate` but does NOT throw if the token is missing.
 * Useful for public endpoints that behave differently when a user is signed in.
 */
export function optionalAuthenticate(
  req: Request,
  _res: Response,
  next: NextFunction
): void {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) {
    return next();
  }
  try {
    const payload: JwtPayload = verifyAccessToken(header.substring(7));
    req.user = {
      id: payload.sub,
      phone: payload.phone,
      role: payload.role,
    };
  } catch {
    // Bad token → treat as anonymous, don't fail the request
  }
  next();
}

export function requireRole(...allowed: UserRole[]) {
  return (req: Request, _res: Response, next: NextFunction): void => {
    if (!req.user) {
      next(ApiError.unauthorized());
      return;
    }
    if (!allowed.includes(req.user.role)) {
      next(ApiError.forbidden(`Requires role: ${allowed.join(' or ')}`));
      return;
    }
    next();
  };
}
