/**
 * OTP utilities — Generate + validate phone verification codes.
 */
import crypto from 'crypto';

const OTP_LENGTH = 6;
const OTP_TTL_MINUTES = 10;
const MAX_ATTEMPTS = 5;

export function generateOtp(): string {
  const max = Math.pow(10, OTP_LENGTH);
  const n = crypto.randomInt(0, max);
  return n.toString().padStart(OTP_LENGTH, '0');
}

export function otpExpiresAt(): Date {
  const d = new Date();
  d.setMinutes(d.getMinutes() + OTP_TTL_MINUTES);
  return d;
}

export const OTP_CONFIG = {
  LENGTH: OTP_LENGTH,
  TTL_MINUTES: OTP_TTL_MINUTES,
  MAX_ATTEMPTS,
};
