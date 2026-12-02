import { Request, Response } from 'express';
import { z } from 'zod';
import { ApiResponse } from '../utils/apiResponse';
import * as cartService from '../services/cart.service';

export const addProductSchema = z.object({
  productId: z.string().uuid(),
  quantity: z.number().int().min(1).max(10000),
});

export const addRentalSchema = z.object({
  rentalItemId: z.string().uuid(),
  quantity: z.number().int().min(1).max(100).default(1),
  startDate: z.coerce.date(),
  endDate: z.coerce.date(),
});

export const updateItemSchema = z
  .object({
    quantity: z.number().int().min(1).max(10000).optional(),
    rentalStartDate: z.coerce.date().optional(),
    rentalEndDate: z.coerce.date().optional(),
  })
  .refine((v) => Object.keys(v).length > 0, 'At least one field required');

export const idParamSchema = z.object({
  id: z.string().uuid('Invalid cart item id'),
});

export async function addProduct(req: Request, res: Response) {
  const data = req.body as z.infer<typeof addProductSchema>;
  const item = await cartService.addProduct(
    req.user!.id,
    data.productId,
    data.quantity
  );
  ApiResponse.created(res, { item }, 'Added to cart');
}

export async function addRental(req: Request, res: Response) {
  const data = req.body as z.infer<typeof addRentalSchema>;
  const item = await cartService.addRental(
    req.user!.id,
    data.rentalItemId,
    data.quantity,
    data.startDate,
    data.endDate
  );
  ApiResponse.created(res, { item }, 'Added to cart');
}

export async function getMyCart(req: Request, res: Response) {
  const cart = await cartService.getCart(req.user!.id);
  ApiResponse.ok(res, { cart });
}

export async function updateItem(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const data = req.body as z.infer<typeof updateItemSchema>;
  const item = await cartService.updateItem(req.user!.id, id, data);
  ApiResponse.ok(res, { item }, 'Cart item updated');
}

export async function removeItem(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  await cartService.removeItem(req.user!.id, id);
  ApiResponse.noContent(res);
}

export async function clear(req: Request, res: Response) {
  const count = await cartService.clear(req.user!.id);
  ApiResponse.ok(res, { removedItems: count }, 'Cart cleared');
}
