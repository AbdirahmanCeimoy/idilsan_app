/**
 * Rental routes — authenticated.
 *
 *   POST   /checkout       customer books cart rentals
 *   GET    /               list (role-filtered)
 *   GET    /:id            get one
 *   PATCH  /:id/confirm    vendor confirms pending
 *   PATCH  /:id/pickup     vendor records pickup → active
 *   PATCH  /:id/return     vendor records return (computes late + refund)
 *   PATCH  /:id/complete   finalize completed
 *   PATCH  /:id/cancel     customer/vendor/admin cancel (only before active)
 *   PATCH  /:id/payment    admin sets payment status
 */
import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { validate } from '../middleware/validate';
import { authenticate } from '../middleware/auth';
import * as controller from '../controllers/rental.controller';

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
  '/:id/confirm',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.confirm)
);

router.patch(
  '/:id/pickup',
  validate(controller.idParamSchema, 'params'),
  validate(controller.pickupSchema),
  asyncHandler(controller.pickup)
);

router.patch(
  '/:id/return',
  validate(controller.idParamSchema, 'params'),
  validate(controller.returnSchema),
  asyncHandler(controller.markReturn)
);

router.patch(
  '/:id/complete',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.complete)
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
