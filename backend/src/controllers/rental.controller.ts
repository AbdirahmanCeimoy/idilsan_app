import { Request, Response } from 'express';
import { z } from 'zod';
import { ApiResponse } from '../utils/apiResponse';
import * as rentalService from '../services/rental.service';

const paymentMethodEnum = z.enum(['evc', 'hormuud', 'cash', 'bank']);
const statusEnum = z.enum([
  'pending',
  'confirmed',
  'active',
  'returned',
  'completed',
  'cancelled',
  'overdue',
]);
const paymentStatusEnum = z.enum([
  'pending',
  'deposit_paid',
  'fully_paid',
  'refunded',
]);

export const checkoutSchema = z.object({
  deliveryAddressId: z.string().uuid(),
  paymentMethod: paymentMethodEnum,
  notes: z.string().max(1000).optional(),
});

export const listQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  status: statusEnum.optional(),
  paymentStatus: paymentStatusEnum.optional(),
  shopId: z.string().uuid().optional(),
  customerId: z.string().uuid().optional(),
});

export const idParamSchema = z.object({
  id: z.string().uuid('Invalid rental id'),
});

export const pickupSchema = z.object({
  conditionPickup: z.record(z.string(), z.unknown()),
});

export const returnSchema = z.object({
  actualReturnDate: z.coerce.date(),
  conditionReturn: z.record(z.string(), z.unknown()),
  damageFee: z.number().min(0).max(9999999).optional(),
});

export const cancelSchema = z.object({
  reason: z.string().min(5).max(500),
});

export const paymentUpdateSchema = z.object({
  paymentStatus: paymentStatusEnum,
});

export async function checkout(req: Request, res: Response) {
  const data = req.body as z.infer<typeof checkoutSchema>;
  const rentals = await rentalService.checkout(req.user!.id, data);
  ApiResponse.created(res, { rentals, count: rentals.length });
}

export async function list(req: Request, res: Response) {
  const q = req.query as z.infer<typeof listQuerySchema>;
  const result = await rentalService.listForUser(
    req.user!.id,
    req.user!.role,
    q
  );
  ApiResponse.ok(res, {
    rentals: result.rows,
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
  const rental = await rentalService.getOne(req.user!.id, req.user!.role, id);
  ApiResponse.ok(res, { rental });
}

export async function confirm(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const rental = await rentalService.confirm(req.user!.id, req.user!.role, id);
  ApiResponse.ok(res, { rental }, 'Rental confirmed');
}

export async function pickup(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const { conditionPickup } = req.body as z.infer<typeof pickupSchema>;
  const rental = await rentalService.markPickup(
    req.user!.id,
    req.user!.role,
    id,
    conditionPickup
  );
  ApiResponse.ok(res, { rental }, 'Pickup recorded');
}

export async function markReturn(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const data = req.body as z.infer<typeof returnSchema>;
  const rental = await rentalService.markReturn(
    req.user!.id,
    req.user!.role,
    id,
    data
  );
  ApiResponse.ok(res, { rental }, 'Return recorded');
}

export async function complete(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const rental = await rentalService.complete(
    req.user!.id,
    req.user!.role,
    id
  );
  ApiResponse.ok(res, { rental }, 'Rental completed');
}

export async function cancel(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const { reason } = req.body as z.infer<typeof cancelSchema>;
  const rental = await rentalService.cancel(
    req.user!.id,
    req.user!.role,
    id,
    reason
  );
  ApiResponse.ok(res, { rental }, 'Rental cancelled');
}

export async function updatePayment(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const { paymentStatus } = req.body as z.infer<typeof paymentUpdateSchema>;
  const rental = await rentalService.setPaymentStatus(
    req.user!.id,
    req.user!.role,
    id,
    paymentStatus
  );
  ApiResponse.ok(res, { rental }, `Payment status: ${paymentStatus}`);
}
