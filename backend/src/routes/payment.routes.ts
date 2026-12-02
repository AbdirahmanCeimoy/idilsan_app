/**
 * Payment routes — authenticated.
 *
 *   POST   /initiate       customer initiates (gateway for evc/hormuud)
 *   GET    /               list payments (role-filtered)
 *   GET    /:id            one payment
 *   PATCH  /:id/confirm    admin or customer (cash/bank only) confirms
 *   PATCH  /:id/fail       admin marks failed
 *   PATCH  /:id/refund     admin refunds
 */
import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { validate } from '../middleware/validate';
import { authenticate } from '../middleware/auth';
import * as controller from '../controllers/payment.controller';

const router = Router();
router.use(authenticate);

router.post(
  '/initiate',
  validate(controller.initiateSchema),
  asyncHandler(controller.initiate)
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
  validate(controller.confirmSchema),
  asyncHandler(controller.confirm)
);

router.patch(
  '/:id/fail',
  validate(controller.idParamSchema, 'params'),
  validate(controller.failSchema),
  asyncHandler(controller.fail)
);

router.patch(
  '/:id/refund',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.refund)
);

export default router;
