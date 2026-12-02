/**
 * Category routes.
 *
 *   GET    /              list active categories    (public)
 *   GET    /admin         list ALL categories       (admin)
 *   GET    /:id           one category              (public)
 *   POST   /              create category           (admin)
 *   PATCH  /:id/activate  re-activate               (admin)
 *   PATCH  /:id/deactivate deactivate                (admin)
 */
import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { validate } from '../middleware/validate';
import { authenticate, requireRole } from '../middleware/auth';
import * as controller from '../controllers/category.controller';

const router = Router();

router.get(
  '/',
  validate(controller.listQuerySchema, 'query'),
  asyncHandler(controller.listPublic)
);

router.get(
  '/admin',
  authenticate,
  requireRole('admin'),
  validate(controller.listQuerySchema, 'query'),
  asyncHandler(controller.listAll)
);

router.post(
  '/',
  authenticate,
  requireRole('admin'),
  validate(controller.createSchema),
  asyncHandler(controller.create)
);

router.get(
  '/:id',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.getOne)
);

router.patch(
  '/:id/activate',
  authenticate,
  requireRole('admin'),
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.activate)
);

router.patch(
  '/:id/deactivate',
  authenticate,
  requireRole('admin'),
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.deactivate)
);

export default router;
