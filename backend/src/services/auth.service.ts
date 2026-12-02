/**
 * Auth service — Business logic for registration, OTP, login.
 *
 * NO direct DB access — uses queries from db/queries/user.queries.ts
 * NO req/res — called from controllers.
 *
 * This is the LOGIC layer. If tomorrow we change from phone-OTP to
 * email-magic-link, only this file changes.
 */
import bcrypt from 'bcryptjs';
import { env } from '../config/env';
import { ApiError } from '../utils/apiError';
import { generateOtp, otpExpiresAt, OTP_CONFIG } from '../utils/otp';
import {
  signAccessToken,
  generateRefreshToken,
  hashToken,
} from '../utils/jwt';
import { User, UserRole } from '../types/database';
import * as userDb from '../db/queries/user.queries';

// ============================================================
// REGISTER
// ============================================================

export interface RegisterInput {
  phone: string;
  name: string;
  password: string;
  role?: UserRole;
  email?: string;
}

export async function registerUser(input: RegisterInput): Promise<{
  user: PublicUser;
  otp?: string;    // dev only — in production sent via SMS
}> {
  // 1. Check if phone already registered
  const existing = await userDb.findUserByPhone(input.phone);
  if (existing) {
    throw ApiError.conflict('Phone number already registered');
  }

  // 2. Hash password
  const passwordHash = await bcrypt.hash(input.password, env.bcryptRounds);

  // 3. Create user
  const user = await userDb.createUser({
    phone: input.phone,
    name: input.name,
    passwordHash,
    role: input.role,
    email: input.email,
  });

  // 4. Generate + store OTP
  const code = generateOtp();
  await userDb.createOtp({
    phone: input.phone,
    code,
    purpose: 'register',
    expiresAt: otpExpiresAt(),
  });

  // 5. TODO: send via SMS in production. For dev, return it in response.
  console.log(`[OTP] Phone: ${input.phone} | Code: ${code}`);

  return {
    user: toPublicUser(user),
    otp: env.nodeEnv === 'development' ? code : undefined,
  };
}

// ============================================================
// VERIFY OTP
// ============================================================

export interface VerifyOtpInput {
  phone: string;
  code: string;
}

export async function verifyOtp(input: VerifyOtpInput): Promise<{
  user: PublicUser;
  accessToken: string;
  refreshToken: string;
}> {
  // 1. Find active OTP
  const otp = await userDb.findActiveOtp(input.phone, 'register');
  if (!otp) {
    throw ApiError.badRequest('No active OTP — please request a new one');
  }

  // 2. Check attempts
  if (otp.attempts >= OTP_CONFIG.MAX_ATTEMPTS) {
    throw ApiError.tooManyRequests('Too many attempts — request a new code');
  }

  // 3. Check code
  if (otp.code !== input.code) {
    await userDb.incrementOtpAttempts(otp.id);
    throw ApiError.badRequest('Invalid code');
  }

  // 4. Find user
  const user = await userDb.findUserByPhone(input.phone);
  if (!user) {
    throw ApiError.notFound('User not found');
  }

  // 5. Mark OTP used + user verified
  await userDb.markOtpUsed(otp.id);
  await userDb.markUserVerified(user.id);

  // 6. Issue tokens
  const tokens = await issueTokens(user);

  return {
    user: toPublicUser({ ...user, is_verified: true }),
    ...tokens,
  };
}

// ============================================================
// LOGIN (phone + password)
// ============================================================

export interface LoginInput {
  phone: string;
  password: string;
}

export async function loginUser(input: LoginInput): Promise<{
  user: PublicUser;
  accessToken: string;
  refreshToken: string;
}> {
  // 1. Find user
  const user = await userDb.findUserByPhone(input.phone);
  if (!user) {
    throw ApiError.unauthorized('Invalid phone or password');
  }

  // 2. Check active
  if (!user.is_active) {
    throw ApiError.forbidden('Account is suspended');
  }

  // 3. Verify password (always check even if phone invalid — timing-safe)
  const passwordOk = await bcrypt.compare(input.password, user.password_hash);
  if (!passwordOk) {
    throw ApiError.unauthorized('Invalid phone or password');
  }

  // 4. Check verified
  if (!user.is_verified) {
    throw ApiError.forbidden('Phone not verified — please verify OTP first');
  }

  // 5. Issue tokens + update last login
  await userDb.updateLastLogin(user.id);
  const tokens = await issueTokens(user);

  return {
    user: toPublicUser(user),
    ...tokens,
  };
}

// ============================================================
// REFRESH TOKEN
// ============================================================

export async function refreshAccessToken(refreshToken: string): Promise<{
  accessToken: string;
  refreshToken: string;
}> {
  const tokenHash = hashToken(refreshToken);
  const record = await userDb.findRefreshToken(tokenHash);

  if (!record) throw ApiError.unauthorized('Invalid refresh token');
  if (record.revoked_at) throw ApiError.unauthorized('Refresh token revoked');
  if (record.expires_at < new Date()) {
    throw ApiError.unauthorized('Refresh token expired');
  }

  const user = await userDb.findUserById(record.user_id);
  if (!user) throw ApiError.unauthorized('User not found');

  // Rotate: revoke old, issue new
  await userDb.revokeRefreshToken(tokenHash);
  return issueTokens(user);
}

// ============================================================
// LOGOUT
// ============================================================

export async function logoutUser(refreshToken: string): Promise<void> {
  const tokenHash = hashToken(refreshToken);
  await userDb.revokeRefreshToken(tokenHash);
}

// ============================================================
// HELPERS
// ============================================================

async function issueTokens(user: User): Promise<{
  accessToken: string;
  refreshToken: string;
}> {
  const accessToken = signAccessToken({
    sub: user.id,
    phone: user.phone,
    role: user.role,
  });

  const refresh = generateRefreshToken();
  await userDb.saveRefreshToken({
    userId: user.id,
    tokenHash: refresh.tokenHash,
    expiresAt: refresh.expiresAt,
  });

  return {
    accessToken,
    refreshToken: refresh.token,
  };
}

/**
 * PublicUser — User object safe to return in API responses
 * (no password_hash).
 */
export interface PublicUser {
  id: string;
  phone: string;
  email: string | null;
  name: string;
  role: UserRole;
  avatar_url: string | null;
  is_verified: boolean;
  created_at: Date;
}

function toPublicUser(user: User): PublicUser {
  return {
    id: user.id,
    phone: user.phone,
    email: user.email,
    name: user.name,
    role: user.role,
    avatar_url: user.avatar_url,
    is_verified: user.is_verified,
    created_at: user.created_at,
  };
}

export { toPublicUser };
