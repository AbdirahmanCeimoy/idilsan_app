/**
 * JWT utilities — Sign + verify tokens.
 *
 * Access token:  short-lived (15 min), sent in Authorization header
 * Refresh token: long-lived (30 days), stored in DB for revocation
 */
import jwt, { SignOptions } from 'jsonwebtoken';
import crypto from 'crypto';
import { env } from '../config/env';
import { UserRole } from '../types/database';

export interface JwtPayload {
  sub: string;       // user id
  phone: string;
  role: UserRole;
}

const ACCESS_TOKEN_TTL = '15m';
const REFRESH_TOKEN_TTL_DAYS = 30;

export function signAccessToken(payload: JwtPayload): string {
  const opts: SignOptions = { expiresIn: ACCESS_TOKEN_TTL };
  return jwt.sign(payload, env.jwt.secret, opts);
}

export function verifyAccessToken(token: string): JwtPayload {
  return jwt.verify(token, env.jwt.secret) as JwtPayload;
}

/**
 * Refresh token = random string stored hashed in DB.
 * We don't JWT-sign it — just a cryptographically-random opaque token.
 */
export function generateRefreshToken(): {
  token: string;
  tokenHash: string;
  expiresAt: Date;
} {
  const token = crypto.randomBytes(64).toString('hex');
  const tokenHash = crypto.createHash('sha256').update(token).digest('hex');
  const expiresAt = new Date();
  expiresAt.setDate(expiresAt.getDate() + REFRESH_TOKEN_TTL_DAYS);
  return { token, tokenHash, expiresAt };
}

export function hashToken(token: string): string {
  return crypto.createHash('sha256').update(token).digest('hex');
}
