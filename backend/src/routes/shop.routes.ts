/**
 * Shop routes — URL to handler mapping.
 *
 * Route table:
 *   POST   /              register a shop     (any authenticated user)
 *   GET    /              list approved shops (public)
 *   GET    /me            my own shop         (authenticated)
 *   GET    /admin         list ALL shops      (admin only)
 *   GET    /:id           one shop            (public if approved, owner/admin otherwise)
 *   PATCH  /:id/approve   approve a shop      (admin only)
 *   PATCH  /:id/reject    reject a shop       (admin only)
 */
import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { validate } from '../middleware/validate';
import {
  authenticate,
  optionalAuthenticate,
  requireRole,
} from '../middleware/auth';
import * as controller from '../controllers/shop.controller';

const router = Router();

// ============================================================
// CREATE — authenticated user registers a shop
// ============================================================
router.post(
  '/',
  authenticate,
  validate(controller.registerShopSchema),
  asyncHandler(controller.register)
);

// ============================================================
// LIST — public listing of APPROVED shops (with pagination + city filter)
// ============================================================
router.get(
  '/',
  validate(controller.listShopsQuerySchema, 'query'),
  asyncHandler(controller.listPublic)
);

// ============================================================
// MY SHOP — current vendor's shop
// ============================================================
router.get('/me', authenticate, asyncHandler(controller.getMine));

// ============================================================
// ADMIN LIST — all shops of any status
// ============================================================
router.get(
  '/admin',
  authenticate,
  requireRole('admin'),
  validate(controller.adminListQuerySchema, 'query'),
  asyncHandler(controller.adminList)
);

// ============================================================
// GET ONE — public if approved, owner/admin otherwise
// ============================================================
router.get(
  '/:id',
  optionalAuthenticate,
  validate(controller.shopIdParamSchema, 'params'),
  asyncHandler(controller.getOne)
);

// ============================================================
// APPROVE — admin only
// ============================================================
router.patch(
  '/:id/approve',
  authenticate,
  requireRole('admin'),
  validate(controller.shopIdParamSchema, 'params'),
  asyncHandler(controller.approve)
);

// ============================================================
// REJECT — admin only, requires a reason
// ============================================================
router.patch(
  '/:id/reject',
  authenticate,
  requireRole('admin'),
  validate(controller.shopIdParamSchema, 'params'),
  validate(controller.rejectShopSchema),
  asyncHandler(controller.reject)
);

export default router;
