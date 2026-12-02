/**
 * Cart routes — all require authentication.
 *
 *   GET    /                      view my cart (grouped by shop, with totals)
 *   POST   /products              add a product
 *   POST   /rentals               add a rental booking
 *   PATCH  /items/:id             update quantity / rental dates
 *   DELETE /items/:id             remove one item
 *   DELETE /                      clear whole cart
 */
import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { validate } from '../middleware/validate';
import { authenticate } from '../middleware/auth';
import * as controller from '../controllers/cart.controller';

const router = Router();

router.use(authenticate);

router.get('/', asyncHandler(controller.getMyCart));

router.post(
  '/products',
  validate(controller.addProductSchema),
  asyncHandler(controller.addProduct)
);

router.post(
  '/rentals',
  validate(controller.addRentalSchema),
  asyncHandler(controller.addRental)
);

router.patch(
  '/items/:id',
  validate(controller.idParamSchema, 'params'),
  validate(controller.updateItemSchema),
  asyncHandler(controller.updateItem)
);

router.delete(
  '/items/:id',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.removeItem)
);

router.delete('/', asyncHandler(controller.clear));

export default router;
