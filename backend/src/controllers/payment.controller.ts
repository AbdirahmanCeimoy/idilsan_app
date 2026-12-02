import { Request, Response } from 'express';
import { z } from 'zod';
import { ApiResponse } from '../utils/apiResponse';
import * as paymentService from '../services/payment.service';

const methodEnum = z.enum(['evc', 'hormuud', 'cash', 'bank']);
const statusEnum = z.enum(['pending', 'completed', 'failed', 'refunded']);

export const initiateSchema = z
  .object({
    orderId: z.string().uuid().optional(),
    rentalId: z.string().uuid().optional(),
    method: methodEnum,
    phone: z.string().min(9).max(20).optional(),
  })
  .refine(
    (v) => !!v.orderId !== !!v.rentalId,
    'Exactly one of orderId or rentalId is required'
  );

export const confirmSchema = z.object({
  externalReference: z.string().max(255).optional(),
});

export const failSchema = z.object({
  reason: z.string().min(3).max(500),
});

export const listQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  status: statusEnum.optional(),
  method: methodEnum.optional(),
  shopId: z.string().uuid().optional(),
});

export const idParamSchema = z.object({
  id: z.string().uuid('Invalid payment id'),
});

export async function initiate(req: Request, res: Response) {
  const data = req.body as z.infer<typeof initiateSchema>;
  const payment = await paymentService.initiate(req.user!.id, data);
  ApiResponse.created(res, { payment });
}

export async function confirm(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const { externalReference } = req.body as z.infer<typeof confirmSchema>;
  const payment = await paymentService.confirm(
    req.user!.id,
    req.user!.role,
    id,
    externalReference
  );
  ApiResponse.ok(res, { payment }, 'Payment confirmed');
}

export async function fail(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const { reason } = req.body as z.infer<typeof failSchema>;
  const payment = await paymentService.fail(
    req.user!.id,
    req.user!.role,
    id,
    reason
  );
  ApiResponse.ok(res, { payment }, 'Payment marked failed');
}

export async function refund(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const payment = await paymentService.refund(
    req.user!.id,
    req.user!.role,
    id
  );
  ApiResponse.ok(res, { payment }, 'Payment refunded');
}

export async function list(req: Request, res: Response) {
  const q = req.query as z.infer<typeof listQuerySchema>;
  const result = await paymentService.listForUser(
    req.user!.id,
    req.user!.role,
    q
  );
  ApiResponse.ok(res, {
    payments: result.rows,
    pagination: {
      page: q.page,
      limit: q.limit,
      total: result.total,
      totalPages: Math.ceil(result.total / q.limit),
    },
  });
}

export async function getOne(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const payment = await paymentService.getOne(
    req.user!.id,
    req.user!.role,
    id
  );
  ApiResponse.ok(res, { payment });
}
