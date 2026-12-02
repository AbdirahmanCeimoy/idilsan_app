/**
 * Auth controller — THIN handlers.
 *
 * Rule: controllers do nothing but
 *   1. extract data from req
 *   2. call service
 *   3. return response
 *
 * All business logic lives in the service.
 */
import { Request, Response } from 'express';
import { z } from 'zod';
import { ApiError } from '../utils/apiError';
import { ApiResponse } from '../utils/apiResponse';
import * as authService from '../services/auth.service';

// ============================================================
// VALIDATION SCHEMAS
// ============================================================

/**
 * Somali phone format: +252 followed by 7-9 digits,
 * OR local format 0 followed by 7-9 digits.
 * We normalise to E.164 (+2526XXXXXXXX).
 */
const phoneSchema = z
  .string()
  .trim()
  .regex(/^(\+2526\d{8}|06\d{8})$/, 'Invalid Somali phone number')
  .transform((v) => (v.startsWith('0') ? `+252${v.substring(1)}` : v));

export const registerSchema = z.object({
  phone: phoneSchema,
  name: z.string().trim().min(2).max(100),
  password: z.string().min(6).max(100),
  email: z.string().email().optional(),
  role: z.enum(['customer', 'vendor']).optional(),
});

export const verifyOtpSchema = z.object({
  phone: phoneSchema,
  code: z.string().length(6).regex(/^\d{6}$/),
});

export const loginSchema = z.object({
  phone: phoneSchema,
  password: z.string().min(1),
});

export const refreshSchema = z.object({
  refreshToken: z.string().min(1),
});

// ============================================================
// HANDLERS
// ============================================================

export async function register(req: Request, res: Response): Promise<void> {
  const data = req.body as z.infer<typeof registerSchema>;
  const result = await authService.registerUser(data);
  ApiResponse.created(
    res,
    result,
    'Registered. Please verify your phone with the OTP sent.'
  );
}

export async function verifyOtp(req: Request, res: Response): Promise<void> {
  const data = req.body as z.infer<typeof verifyOtpSchema>;
  const result = await authService.verifyOtp(data);
  ApiResponse.ok(res, result, 'Phone verified successfully');
}

export async function login(req: Request, res: Response): Promise<void> {
  const data = req.body as z.infer<typeof loginSchema>;
  const result = await authService.loginUser(data);
  ApiResponse.ok(res, result, 'Login successful');
}

export async function refresh(req: Request, res: Response): Promise<void> {
  const { refreshToken } = req.body as z.infer<typeof refreshSchema>;
  const result = await authService.refreshAccessToken(refreshToken);
  ApiResponse.ok(res, result);
}

export async function me(req: Request, res: Response): Promise<void> {
  if (!req.user) throw ApiError.unauthorized();
  ApiResponse.ok(res, { user: req.user });
}

export async function logout(req: Request, res: Response): Promise<void> {
  const { refreshToken } = req.body as z.infer<typeof refreshSchema>;
  await authService.logoutUser(refreshToken);
  ApiResponse.ok(res, null, 'Logged out');
}
