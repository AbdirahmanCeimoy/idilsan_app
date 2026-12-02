/**
 * Rental Item controller — Zod schemas + thin handlers.
 */
import { Request, Response } from 'express';
import { z } from 'zod';
import { ApiResponse } from '../utils/apiResponse';
import * as rentalService from '../services/rentalItem.service';

const conditionEnum = z.enum(['new', 'excellent', 'good', 'fair']);

export const createSchema = z.object({
  categoryId: z.string().uuid(),
  name: z.string().min(2).max(200),
  description: z.string().max(5000).optional(),
  images: z.array(z.string().url()).max(10).optional(),
  hourlyRate: z.number().positive().max(9999999).optional(),
  dailyRate: z.number().positive().max(9999999),
  weeklyRate: z.number().positive().max(9999999).optional(),
  monthlyRate: z.number().positive().max(9999999).optional(),
  deposit: z.number().min(0).max(9999999).default(0),
  requiresOperator: z.boolean().default(false),
  operatorFeePerDay: z.number().positive().max(9999999).optional(),
  quantity: z.number().int().min(1).default(1),
  condition: conditionEnum.default('good'),
  specifications: z.record(z.string(), z.unknown()).optional(),
  tags: z.array(z.string().max(50)).max(20).optional(),
  deliveryAvailable: z.boolean().default(false),
  deliveryFee: z.number().min(0).max(9999999).optional(),
  rules: z.array(z.string().max(200)).max(20).optional(),
  lateFeePerHour: z.number().min(0).max(9999999).default(5),
  gracePeriodMinutes: z.number().int().min(0).max(1440).default(60),
});

export const updateSchema = z
  .object({
    categoryId: z.string().uuid().optional(),
    name: z.string().min(2).max(200).optional(),
    description: z.string().max(5000).optional(),
    images: z.array(z.string().url()).max(10).optional(),
    hourlyRate: z.number().positive().max(9999999).nullable().optional(),
    dailyRate: z.number().positive().max(9999999).optional(),
    weeklyRate: z.number().positive().max(9999999).nullable().optional(),
    monthlyRate: z.number().positive().max(9999999).nullable().optional(),
    deposit: z.number().min(0).max(9999999).optional(),
    requiresOperator: z.boolean().optional(),
    operatorFeePerDay: z
      .number()
      .positive()
      .max(9999999)
      .nullable()
      .optional(),
    quantity: z.number().int().min(1).optional(),
    condition: conditionEnum.optional(),
    specifications: z.record(z.string(), z.unknown()).nullable().optional(),
    tags: z.array(z.string().max(50)).max(20).optional(),
    deliveryAvailable: z.boolean().optional(),
    deliveryFee: z.number().min(0).max(9999999).nullable().optional(),
    rules: z.array(z.string().max(200)).max(20).optional(),
    lateFeePerHour: z.number().min(0).max(9999999).optional(),
    gracePeriodMinutes: z.number().int().min(0).max(1440).optional(),
    isActive: z.boolean().optional(),
  })
  .refine((v) => Object.keys(v).length > 0, 'At least one field required');

export const listPublicQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  categoryId: z.string().uuid().optional(),
  shopId: z.string().uuid().optional(),
  condition: conditionEnum.optional(),
  minDaily: z.coerce.number().min(0).optional(),
  maxDaily: z.coerce.number().min(0).optional(),
  requiresOperator: z.coerce.boolean().optional(),
  deliveryAvailable: z.coerce.boolean().optional(),
  search: z.string().max(200).optional(),
});

export const myListQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
});

export const idParamSchema = z.object({
  id: z.string().uuid('Invalid rental item id'),
});

export async function create(req: Request, res: Response) {
  const data = req.body as z.infer<typeof createSchema>;
  const item = await rentalService.createRentalItem(req.user!.id, data);
  ApiResponse.created(res, { rentalItem: item });
}

export async function listPublic(req: Request, res: Response) {
  const q = req.query as z.infer<typeof listPublicQuerySchema>;
  const result = await rentalService.listPublic(q);
  ApiResponse.ok(res, {
    rentalItems: result.rows,
    pagination: {
      page: q.page,
      limit: q.limit,
      total: result.total,
      totalPages: Math.ceil(result.total / q.limit),
    },
  });
}

export async function listMine(req: Request, res: Response) {
  const q = req.query as z.infer<typeof myListQuerySchema>;
  const result = await rentalService.listMine(req.user!.id, q.page, q.limit);
  ApiResponse.ok(res, {
    rentalItems: result.rows,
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
  const item = await rentalService.getPublicById(id);
  ApiResponse.ok(res, { rentalItem: item });
}

export async function update(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const data = req.body as z.infer<typeof updateSchema>;
  const item = await rentalService.updateRentalItem(req.user!.id, id, data);
  ApiResponse.ok(res, { rentalItem: item }, 'Rental item updated');
}

export async function remove(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  await rentalService.deleteRentalItem(req.user!.id, id);
  ApiResponse.noContent(res);
}
