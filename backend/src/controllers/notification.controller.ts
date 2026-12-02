import { Request, Response } from 'express';
import { z } from 'zod';
import { ApiResponse } from '../utils/apiResponse';
import * as notifService from '../services/notification.service';

const typeEnum = z.enum([
  'order_update',
  'payment',
  'rental_reminder',
  'rental_overdue',
  'review',
  'promotion',
  'system',
]);

export const listQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  unreadOnly: z.coerce.boolean().optional(),
  type: typeEnum.optional(),
});

export const idParamSchema = z.object({
  id: z.string().uuid('Invalid notification id'),
});

export async function listMine(req: Request, res: Response) {
  const q = req.query as z.infer<typeof listQuerySchema>;
  const result = await notifService.listMine(req.user!.id, q);
  ApiResponse.ok(res, {
    notifications: result.rows,
    pagination: {
      page: q.page,
      limit: q.limit,
      total: result.total,
      totalPages: Math.ceil(result.total / q.limit),
    },
  });
}

export async function unreadCount(req: Request, res: Response) {
  const count = await notifService.unreadCount(req.user!.id);
  ApiResponse.ok(res, { unreadCount: count });
}

export async function markRead(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const n = await notifService.markRead(req.user!.id, id);
  if (!n) return ApiResponse.ok(res, {}, 'Notification not found');
  ApiResponse.ok(res, { notification: n }, 'Marked read');
}

export async function markAllRead(req: Request, res: Response) {
  const count = await notifService.markAllRead(req.user!.id);
  ApiResponse.ok(res, { markedRead: count });
}

export async function remove(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  await notifService.remove(req.user!.id, id);
  ApiResponse.noContent(res);
}
