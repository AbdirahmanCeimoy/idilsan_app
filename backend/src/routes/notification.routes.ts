/**
 * Notification routes — all authenticated.
 *
 *   GET    /                  list my notifications (filters: unreadOnly, type)
 *   GET    /unread-count      count of unread
 *   PATCH  /read-all          mark all my unread as read
 *   PATCH  /:id/read          mark one as read
 *   DELETE /:id               delete a notification
 */
import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { validate } from '../middleware/validate';
import { authenticate } from '../middleware/auth';
import * as controller from '../controllers/notification.controller';

const router = Router();
router.use(authenticate);

router.get(
  '/',
  validate(controller.listQuerySchema, 'query'),
  asyncHandler(controller.listMine)
);

router.get('/unread-count', asyncHandler(controller.unreadCount));

router.patch('/read-all', asyncHandler(controller.markAllRead));

router.patch(
  '/:id/read',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.markRead)
);

router.delete(
  '/:id',
  validate(controller.idParamSchema, 'params'),
  asyncHandler(controller.remove)
);

export default router;
