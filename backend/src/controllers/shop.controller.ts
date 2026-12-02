/**
 * Shop controller — thin HTTP handlers.
 *
 * Responsibilities (all small, none business-logic):
 *   - Validate request body/query with Zod
 *   - Call the service
 *   - Return a standard ApiResponse
 *
 * If a handler grows beyond ~15 lines, move the logic into the service.
 */
import { Request, Response } from 'express';
import { z } from 'zod';
import { ApiResponse } from '../utils/apiResponse';
import { ApiError } from '../utils/apiError';
import * as shopService from '../services/shop.service';

// ============================================================
// SCHEMAS
// ============================================================

// Somali phone: +252 6X XXX XXXX or 06X XXX XXXX (9 digits after +252)
const phoneSchema = z
  .string()
  .regex(/^(\+2526\d{8}|06\d{8})$/, 'Invalid Somali phone number')
  .transform((v) => (v.startsWith('0') ? `+252${v.slice(1)}` : v));

export const registerShopSchema = z.object({
  name: z.string().min(2).max(200),
  phone: phoneSchema,
  city: z.string().min(2).max(100),
  description: z.string().max(2000).optional(),
  whatsapp: z.string().max(20).optional(),
  email: z.string().email().optional(),
  district: z.string().max(100).optional(),
  street: z.string().max(255).optional(),
  latitude: z.number().min(-90).max(90).optional(),
  longitude: z.number().min(-180).max(180).optional(),
});

export const listShopsQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  city: z.string().max(100).optional(),
});

export const adminListQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  status: z
    .enum(['pending', 'approved', 'suspended', 'rejected'])
    .optional(),
});

export const rejectShopSchema = z.object({
  reason: z.string().min(5).max(500),
});

export const shopIdParamSchema = z.object({
  id: z.string().uuid('Invalid shop id'),
});

// ============================================================
// HANDLERS
// ============================================================

export async function register(req: Request, res: Response) {
  const data = req.body as z.infer<typeof registerShopSchema>;
  const shop = await shopService.registerShop(req.user!.id, data);
  ApiResponse.created(res, { shop });
}

export async function listPublic(req: Request, res: Response) {
  const query = req.query as z.infer<typeof listShopsQuerySchema>;
  const result = await shopService.getPublicShops(
    query.page,
    query.limit,
    query.city
  );
  ApiResponse.ok(res, {
    shops: result.rows,
    pagination: {
      page: query.page,
      limit: query.limit,
      total: result.total,
      totalPages: Math.ceil(result.total / query.limit),
    },
  });
}

export async function getOne(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof shopIdParamSchema>;
  const shop = await shopService.getShopById(id);

  // If not approved, only the owner or an admin can see it
  if (shop.status !== 'approved') {
    const user = req.user;
    const isOwner = user?.id === shop.owner_id;
    const isAdmin = user?.role === 'admin';
    if (!isOwner && !isAdmin) {
      throw ApiError.notFound('Shop not found');
    }
  }

  ApiResponse.ok(res, { shop });
}

export async function getMine(req: Request, res: Response) {
  const shop = await shopService.getMyShop(req.user!.id);
  ApiResponse.ok(res, { shop });
}

export async function approve(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof shopIdParamSchema>;
  const shop = await shopService.approveShop(id);
  ApiResponse.ok(res, { shop }, 'Shop approved');
}

export async function reject(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof shopIdParamSchema>;
  const { reason } = req.body as z.infer<typeof rejectShopSchema>;
  const shop = await shopService.rejectShop(id, reason);
  ApiResponse.ok(res, { shop }, 'Shop rejected');
}

export async function adminList(req: Request, res: Response) {
  const query = req.query as z.infer<typeof adminListQuerySchema>;
  const result = await shopService.getAllShops(
    query.page,
    query.limit,
    query.status
  );
  ApiResponse.ok(res, {
    shops: result.rows,
    pagination: {
      page: query.page,
      limit: query.limit,
      total: result.total,
      totalPages: Math.ceil(result.total / query.limit),
    },
  });
}
