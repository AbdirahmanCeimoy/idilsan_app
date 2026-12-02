/**
 * Rental Item routes.
 *
 *   POST   /              create rental item     (authenticated vendor)
 *   GET    /              public listing         (anyone)
 *   GET    /mine          my shop's rentals      (authenticated vendor)
 *   GET    /:id           public get one         (anyone)
 *   PATCH  /:id           update                 (owner vendor)
 *   DELETE /:id           delete                 (owner vendor)
 */
import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { validate } from '../middleware/validate';
import { authenticate } from '../middleware/auth';
import * as controller from '../controllers/rentalItem.controller';

const router = Router();

router.post(
  '/',
  authenticate,
  validate(controller.createSchema),
  asyncHandler(controller.create)
);

router.get(
  '/',
  validate(controller.listPublicQuerySchema, 'query'),
  asyncHandler(controller.listPublic)
);

router.get(
  '/mine',
  authenticate,
  validate(controller.myListQuerySchema, 'query'),
  asyncHandler(controller.listMine)
);

router.get(
  '/:id',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.getOne)
);

router.patch(
  '/:id',
  authenticate,
  validate(controller.idParamSchema, 'params'),
  validate(controller.updateSchema),
  asyncHandler(controller.update)
);

router.delete(
  '/:id',
  authenticate,
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.remove)
);

export default router;
