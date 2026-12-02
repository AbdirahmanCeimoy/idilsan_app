/**
 * User queries — Direct SQL to users + otp_codes + refresh_tokens tables.
 *
 * Why separate from service? If we switch to Supabase client or an ORM,
 * only this file changes.
 */
import { pool } from '../../config/database';
import { User, OtpCode, UserRole } from '../../types/database';

export async function findUserByPhone(phone: string): Promise<User | null> {
  const result = await pool.query<User>(
    'SELECT * FROM users WHERE phone = $1 LIMIT 1',
    [phone]
  );
  return result.rows[0] ?? null;
}

export async function findUserById(id: string): Promise<User | null> {
  const result = await pool.query<User>(
    'SELECT * FROM users WHERE id = $1 LIMIT 1',
    [id]
  );
  return result.rows[0] ?? null;
}

export async function createUser(input: {
  phone: string;
  name: string;
  passwordHash: string;
  role?: UserRole;
  email?: string;
}): Promise<User> {
  const result = await pool.query<User>(
    `INSERT INTO users (phone, name, password_hash, role, email)
     VALUES ($1, $2, $3, $4, $5)
     RETURNING *`,
    [
      input.phone,
      input.name,
      input.passwordHash,
      input.role ?? 'customer',
      input.email ?? null,
    ]
  );
  return result.rows[0];
}

export async function markUserVerified(userId: string): Promise<void> {
  await pool.query(
    `UPDATE users SET is_verified = TRUE, last_login_at = NOW() WHERE id = $1`,
    [userId]
  );
}

export async function updateLastLogin(userId: string): Promise<void> {
  await pool.query(`UPDATE users SET last_login_at = NOW() WHERE id = $1`, [
    userId,
  ]);
}

// ============================================================
// OTP
// ============================================================

export async function createOtp(input: {
  phone: string;
  code: string;
  purpose: 'register' | 'login' | 'password_reset';
  expiresAt: Date;
}): Promise<OtpCode> {
  const result = await pool.query<OtpCode>(
    `INSERT INTO otp_codes (phone, code, purpose, expires_at)
     VALUES ($1, $2, $3, $4)
     RETURNING *`,
    [input.phone, input.code, input.purpose, input.expiresAt]
  );
  return result.rows[0];
}

export async function findActiveOtp(
  phone: string,
  purpose: 'register' | 'login' | 'password_reset'
): Promise<OtpCode | null> {
  const result = await pool.query<OtpCode>(
    `SELECT * FROM otp_codes
     WHERE phone = $1 AND purpose = $2
       AND used_at IS NULL AND expires_at > NOW()
     ORDER BY created_at DESC
     LIMIT 1`,
    [phone, purpose]
  );
  return result.rows[0] ?? null;
}

export async function incrementOtpAttempts(otpId: string): Promise<void> {
  await pool.query(
    'UPDATE otp_codes SET attempts = attempts + 1 WHERE id = $1',
    [otpId]
  );
}

export async function markOtpUsed(otpId: string): Promise<void> {
  await pool.query('UPDATE otp_codes SET used_at = NOW() WHERE id = $1', [
    otpId,
  ]);
}

// ============================================================
// REFRESH TOKENS
// ============================================================

export async function saveRefreshToken(input: {
  userId: string;
  tokenHash: string;
  expiresAt: Date;
  deviceInfo?: Record<string, unknown>;
}): Promise<void> {
  await pool.query(
    `INSERT INTO refresh_tokens (user_id, token_hash, expires_at, device_info)
     VALUES ($1, $2, $3, $4)`,
    [
      input.userId,
      input.tokenHash,
      input.expiresAt,
      input.deviceInfo ? JSON.stringify(input.deviceInfo) : null,
    ]
  );
}

export async function findRefreshToken(
  tokenHash: string
): Promise<{ user_id: string; expires_at: Date; revoked_at: Date | null } | null> {
  const result = await pool.query(
    `SELECT user_id, expires_at, revoked_at
     FROM refresh_tokens
     WHERE token_hash = $1
     LIMIT 1`,
    [tokenHash]
  );
  return result.rows[0] ?? null;
}

export async function revokeRefreshToken(tokenHash: string): Promise<void> {
  await pool.query(
    'UPDATE refresh_tokens SET revoked_at = NOW() WHERE token_hash = $1',
    [tokenHash]
  );
}

export async function revokeAllUserTokens(userId: string): Promise<void> {
  await pool.query(
    `UPDATE refresh_tokens SET revoked_at = NOW()
     WHERE user_id = $1 AND revoked_at IS NULL`,
    [userId]
  );
}
