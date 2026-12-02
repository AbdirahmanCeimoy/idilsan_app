/**
 * Address routes — all require authentication, all scoped to the caller.
 *
 *   POST   /                  create address
 *   GET    /                  list my addresses
 *   GET    /:id               get one
 *   PATCH  /:id               update
 *   PATCH  /:id/set-default   set as default (clears others)
 *   DELETE /:id               delete
 */
import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { validate } from '../middleware/validate';
import { authenticate } from '../middleware/auth';
import * as controller from '../controllers/address.controller';

const router = Router();

router.use(authenticate); // every route below needs auth

router.post(
  '/',
  validate(controller.createSchema),
  asyncHandler(controller.create)
);

router.get('/', asyncHandler(controller.listMine));

router.get(
  '/:id',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.getOne)
);

router.patch(
  '/:id/set-default',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.setDefault)
);

router.patch(
  '/:id',
  validate(controller.idParamSchema, 'params'),
  validate(controller.updateSchema),
  asyncHandler(controller.update)
);

router.delete(
  '/:id',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.remove)
);

export default router;
