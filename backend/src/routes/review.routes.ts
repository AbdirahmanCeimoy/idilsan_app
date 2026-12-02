/**
 * Review routes.
 *
 *   PUBLIC
 *     GET    /                    public listing (filters)
 *     GET    /:id                 one review
 *     POST   /:id/helpful         anyone marks helpful
 *
 *   AUTHENTICATED
 *     POST   /products            customer reviews a product
 *     POST   /rentals             customer reviews a rental
 *     GET    /mine                my reviews
 *     PATCH  /:id                 author updates (7-day window)
 *     DELETE /:id                 author or admin deletes
 *     PATCH  /:id/reply           vendor replies on own shop review
 */
import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { validate } from '../middleware/validate';
import { authenticate } from '../middleware/auth';
import * as controller from '../controllers/review.controller';

const router = Router();

// Public first (no auth middleware)
router.get(
  '/',
  validate(controller.listPublicQuerySchema, 'query'),
  asyncHandler(controller.listPublic)
);

// Authenticated routes below — note `mine` must come BEFORE `:id` so it
// isn't matched by the id pattern.
router.get(
  '/mine',
  authenticate,
  validate(controller.myListQuerySchema, 'query'),
  asyncHandler(controller.listMine)
);

router.post(
  '/products',
  authenticate,
  validate(controller.createProductReviewSchema),
  asyncHandler(controller.createForProduct)
);

router.post(
  '/rentals',
  authenticate,
  validate(controller.createRentalReviewSchema),
  asyncHandler(controller.createForRental)
);

router.get(
  '/:id',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.getOne)
);

router.post(
  '/:id/helpful',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.markHelpful)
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

router.patch(
  '/:id/reply',
  authenticate,
  validate(controller.idParamSchema, 'params'),
  validate(controller.replySchema),
  asyncHandler(controller.shopReply)
);

export default router;
