/**
 * Category controller.
 */
import { Request, Response } from 'express';
import { z } from 'zod';
import { ApiResponse } from '../utils/apiResponse';
import * as catService from '../services/category.service';

export const listQuerySchema = z.object({
  type: z.enum(['material', 'rental']).optional(),
});

export const createSchema = z.object({
  name: z.string().min(2).max(100),
  type: z.enum(['material', 'rental']),
  icon: z.string().max(50).optional(),
  description: z.string().max(1000).optional(),
  sortOrder: z.number().int().min(0).max(1000).optional(),
});

export const idParamSchema = z.object({
  id: z.string().uuid('Invalid category id'),
});

export async function listPublic(req: Request, res: Response) {
  const { type } = req.query as z.infer<typeof listQuerySchema>;
  const categories = await catService.listPublic(type);
  ApiResponse.ok(res, { categories, count: categories.length });
}

export async function listAll(req: Request, res: Response) {
  const { type } = req.query as z.infer<typeof listQuerySchema>;
  const categories = await catService.listAll(type);
  ApiResponse.ok(res, { categories, count: categories.length });
}

export async function getOne(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const category = await catService.getById(id);
  ApiResponse.ok(res, { category });
}

export async function create(req: Request, res: Response) {
  const data = req.body as z.infer<typeof createSchema>;
  const category = await catService.createCategory(data);
  ApiResponse.created(res, { category });
}

export async function activate(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const category = await catService.activate(id);
  ApiResponse.ok(res, { category }, 'Category activated');
}

export async function deactivate(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const category = await catService.deactivate(id);
  ApiResponse.ok(res, { category }, 'Category deactivated');
}
