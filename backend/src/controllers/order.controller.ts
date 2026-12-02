import { Request, Response } from 'express';
import { z } from 'zod';
import { ApiResponse } from '../utils/apiResponse';
import * as orderService from '../services/order.service';

const paymentMethodEnum = z.enum(['evc', 'hormuud', 'cash', 'bank']);
const orderStatusEnum = z.enum([
  'pending',
  'confirmed',
  'processing',
  'shipping',
  'delivered',
  'cancelled',
  'refunded',
]);
const paymentStatusEnum = z.enum(['pending', 'paid', 'failed', 'refunded']);

export const checkoutSchema = z.object({
  deliveryAddressId: z.string().uuid(),
  paymentMethod: paymentMethodEnum,
  notes: z.string().max(1000).optional(),
});

export const listQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  status: orderStatusEnum.optional(),
  paymentStatus: paymentStatusEnum.optional(),
  shopId: z.string().uuid().optional(),
  customerId: z.string().uuid().optional(),
});

export const idParamSchema = z.object({
  id: z.string().uuid('Invalid order id'),
});

export const advanceStatusSchema = z.object({
  status: z.enum([
    'confirmed',
    'processing',
    'shipping',
    'delivered',
    'refunded',
  ]),
});

export const cancelSchema = z.object({
  reason: z.string().min(5).max(500),
});

export const paymentUpdateSchema = z.object({
  paymentStatus: paymentStatusEnum,
  reference: z.string().max(255).optional(),
});

export async function checkout(req: Request, res: Response) {
  const data = req.body as z.infer<typeof checkoutSchema>;
  const orders = await orderService.checkout(req.user!.id, data);
  ApiResponse.created(res, { orders, count: orders.length });
}

export async function list(req: Request, res: Response) {
  const q = req.query as z.infer<typeof listQuerySchema>;
  const result = await orderService.listForUser(
    req.user!.id,
    req.user!.role,
    q
  );
  ApiResponse.ok(res, {
    orders: result.rows,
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
  const order = await orderService.getOne(req.user!.id, req.user!.role, id);
  ApiResponse.ok(res, { order });
}

export async function advanceStatus(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const { status } = req.body as z.infer<typeof advanceStatusSchema>;
  const order = await orderService.vendorAdvanceStatus(
    req.user!.id,
    req.user!.role,
    id,
    status
  );
  ApiResponse.ok(res, { order }, `Order marked as ${status}`);
}

export async function cancel(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const { reason } = req.body as z.infer<typeof cancelSchema>;
  const order = await orderService.cancelOrder(
    req.user!.id,
    req.user!.role,
    id,
    reason
  );
  ApiResponse.ok(res, { order }, 'Order cancelled');
}

export async function updatePayment(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const { paymentStatus, reference } = req.body as z.infer<
    typeof paymentUpdateSchema
  >;
  const order = await orderService.setPaymentStatus(
    req.user!.id,
    req.user!.role,
    id,
    paymentStatus,
    reference
  );
  ApiResponse.ok(res, { order }, `Payment marked as ${paymentStatus}`);
}
