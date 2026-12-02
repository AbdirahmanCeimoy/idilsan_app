import { Request, Response } from 'express';
import { z } from 'zod';
import { ApiResponse } from '../utils/apiResponse';
import * as reviewService from '../services/review.service';

export const createProductReviewSchema = z.object({
  orderId: z.string().uuid(),
  productId: z.string().uuid(),
  rating: z.number().int().min(1).max(5),
  title: z.string().max(200).optional(),
  comment: z.string().max(5000).optional(),
  images: z.array(z.string().url()).max(10).optional(),
});

export const createRentalReviewSchema = z.object({
  rentalId: z.string().uuid(),
  rating: z.number().int().min(1).max(5),
  title: z.string().max(200).optional(),
  comment: z.string().max(5000).optional(),
  images: z.array(z.string().url()).max(10).optional(),
});

export const updateSchema = z
  .object({
    rating: z.number().int().min(1).max(5).optional(),
    title: z.string().max(200).nullable().optional(),
    comment: z.string().max(5000).nullable().optional(),
    images: z.array(z.string().url()).max(10).optional(),
  })
  .refine((v) => Object.keys(v).length > 0, 'At least one field required');

export const listPublicQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  productId: z.string().uuid().optional(),
  rentalItemId: z.string().uuid().optional(),
  shopId: z.string().uuid().optional(),
  minRating: z.coerce.number().int().min(1).max(5).optional(),
});

export const myListQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
});

export const idParamSchema = z.object({
  id: z.string().uuid('Invalid review id'),
});

export const replySchema = z.object({
  reply: z.string().min(1).max(2000),
});

export async function createForProduct(req: Request, res: Response) {
  const data = req.body as z.infer<typeof createProductReviewSchema>;
  const review = await reviewService.createProductReview(req.user!.id, data);
  ApiResponse.created(res, { review });
}

export async function createForRental(req: Request, res: Response) {
  const data = req.body as z.infer<typeof createRentalReviewSchema>;
  const review = await reviewService.createRentalReview(req.user!.id, data);
  ApiResponse.created(res, { review });
}

export async function listPublic(req: Request, res: Response) {
  const q = req.query as z.infer<typeof listPublicQuerySchema>;
  const result = await reviewService.listPublic(q);
  ApiResponse.ok(res, {
    reviews: result.rows,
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
  const result = await reviewService.listMine(req.user!.id, q.page, q.limit);
  ApiResponse.ok(res, {
    reviews: result.rows,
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
  const review = await reviewService.getOne(id);
  ApiResponse.ok(res, { review });
}

export async function update(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const data = req.body as z.infer<typeof updateSchema>;
  const review = await reviewService.update(req.user!.id, id, data);
  ApiResponse.ok(res, { review }, 'Review updated');
}

export async function remove(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  await reviewService.remove(req.user!.id, req.user!.role, id);
  ApiResponse.noContent(res);
}

export async function markHelpful(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const review = await reviewService.markHelpful(id);
  ApiResponse.ok(res, { review }, 'Marked helpful');
}

export async function shopReply(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const { reply } = req.body as z.infer<typeof replySchema>;
  const review = await reviewService.shopReply(
    req.user!.id,
    req.user!.role,
    id,
    reply
  );
  ApiResponse.ok(res, { review }, 'Reply posted');
}
