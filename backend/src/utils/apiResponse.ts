/**
 * ApiResponse — Standard response shape for all endpoints.
 *
 * Why: Every endpoint returns the SAME shape so the mobile app
 * knows what to expect.
 *
 * Success:
 *   { success: true, data: {...}, message?: "..." }
 *
 * Error (handled by errorHandler middleware):
 *   { success: false, error: "...", details?: {...} }
 */
import { Response } from 'express';

export interface SuccessResponse<T> {
  success: true;
  data: T;
  message?: string;
  meta?: Record<string, unknown>;
}

export const ApiResponse = {
  ok<T>(res: Response, data: T, message?: string, meta?: Record<string, unknown>) {
    const body: SuccessResponse<T> = { success: true, data };
    if (message) body.message = message;
    if (meta) body.meta = meta;
    return res.status(200).json(body);
  },

  created<T>(res: Response, data: T, message = 'Created successfully') {
    return res.status(201).json({ success: true, data, message });
  },

  noContent(res: Response) {
    return res.status(204).send();
  },
};
