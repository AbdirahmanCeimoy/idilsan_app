/**
 * Order routes — all require authentication.
 *
 *   POST   /checkout           customer checks out cart
 *   GET    /                   list orders (role-filtered)
 *   GET    /:id                get one (role-filtered access)
 *   PATCH  /:id/status         vendor/admin advances status
 *   PATCH  /:id/cancel         customer/vendor/admin cancels
 *   PATCH  /:id/payment        admin marks payment status
 */
import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { validate } from '../middleware/validate';
import { authenticate } from '../middleware/auth';
import * as controller from '../controllers/order.controller';

const router = Router();

router.use(authenticate);

router.post(
  '/checkout',
  validate(controller.checkoutSchema),
  asyncHandler(controller.checkout)
);

router.get(
  '/',
  validate(controller.listQuerySchema, 'query'),
  asyncHandler(controller.list)
);

router.get(
  '/:id',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.getOne)
);

router.patch(
  '/:id/status',
  validate(controller.idParamSchema, 'params'),
  validate(controller.advanceStatusSchema),
  asyncHandler(controller.advanceStatus)
);

router.patch(
  '/:id/cancel',
  validate(controller.idParamSchema, 'params'),
  validate(controller.cancelSchema),
  asyncHandler(controller.cancel)
);

router.patch(
  '/:id/payment',
  validate(controller.idParamSchema, 'params'),
  validate(controller.paymentUpdateSchema),
  asyncHandler(controller.updatePayment)
);

export default router;
