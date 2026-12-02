/**
 * Auth routes — URL to handler mapping.
 *
 * Structure:
 *   HTTP method + URL → middleware chain → controller function
 */
import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { validate } from '../middleware/validate';
import { authenticate } from '../middleware/auth';
import * as controller from '../controllers/auth.controller';

const router = Router();

router.post(
  '/register',
  validate(controller.registerSchema),
  asyncHandler(controller.register)
);

router.post(
  '/verify-otp',
  validate(controller.verifyOtpSchema),
  asyncHandler(controller.verifyOtp)
);

router.post(
  '/login',
  validate(controller.loginSchema),
  asyncHandler(controller.login)
);

router.post(
  '/refresh',
  validate(controller.refreshSchema),
  asyncHandler(controller.refresh)
);

router.get('/me', authenticate, asyncHandler(controller.me));

router.post(
  '/logout',
  validate(controller.refreshSchema),
  asyncHandler(controller.logout)
);

export default router;
