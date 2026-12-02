import { Request, Response } from 'express';
import { z } from 'zod';
import { ApiResponse } from '../utils/apiResponse';
import * as addressService from '../services/address.service';

export const createSchema = z.object({
  label: z.string().min(1).max(50),
  city: z.string().min(2).max(100),
  district: z.string().max(100).optional(),
  street: z.string().max(255).optional(),
  landmark: z.string().max(255).optional(),
  latitude: z.number().min(-90).max(90).optional(),
  longitude: z.number().min(-180).max(180).optional(),
});

export const updateSchema = z
  .object({
    label: z.string().min(1).max(50).optional(),
    city: z.string().min(2).max(100).optional(),
    district: z.string().max(100).nullable().optional(),
    street: z.string().max(255).nullable().optional(),
    landmark: z.string().max(255).nullable().optional(),
    latitude: z.number().min(-90).max(90).nullable().optional(),
    longitude: z.number().min(-180).max(180).nullable().optional(),
  })
  .refine((v) => Object.keys(v).length > 0, 'At least one field required');

export const idParamSchema = z.object({
  id: z.string().uuid('Invalid address id'),
});

export async function create(req: Request, res: Response) {
  const data = req.body as z.infer<typeof createSchema>;
  const address = await addressService.create(req.user!.id, data);
  ApiResponse.created(res, { address });
}

export async function listMine(req: Request, res: Response) {
  const addresses = await addressService.listMine(req.user!.id);
  ApiResponse.ok(res, { addresses, count: addresses.length });
}

export async function getOne(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const address = await addressService.getOne(req.user!.id, id);
  ApiResponse.ok(res, { address });
}

export async function update(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const data = req.body as z.infer<typeof updateSchema>;
  const address = await addressService.update(req.user!.id, id, data);
  ApiResponse.ok(res, { address }, 'Address updated');
}

export async function remove(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  await addressService.remove(req.user!.id, id);
  ApiResponse.noContent(res);
}

export async function setDefault(req: Request, res: Response) {
  const { id } = req.params as z.infer<typeof idParamSchema>;
  const address = await addressService.setDefault(req.user!.id, id);
  ApiResponse.ok(res, { address }, 'Set as default');
}
