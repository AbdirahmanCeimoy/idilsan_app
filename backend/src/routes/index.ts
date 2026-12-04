/**
 * Routes index — combines all route modules.
 *
 * Mount at /api in index.ts so URLs become:
 *   POST /api/auth/register
 *   POST /api/auth/login
 *   ...
 *
 * When you add new resources (products, orders, etc.),
 * create their own route file and register below.
 */
import { Router } from 'express';
import authRoutes from './auth.routes';
import shopRoutes from './shop.routes';
import categoryRoutes from './category.routes';
import productRoutes from './product.routes';
import rentalItemRoutes from './rentalItem.routes';
import addressRoutes from './address.routes';
import cartRoutes from './cart.routes';
import orderRoutes from './order.routes';
import rentalRoutes from './rental.routes';
import reviewRoutes from './review.routes';
import paymentRoutes from './payment.routes';
import notificationRoutes from './notification.routes';
import uploadRoutes from './upload.routes';

const router = Router();

router.use('/auth', authRoutes);
router.use('/shops', shopRoutes);
router.use('/categories', categoryRoutes);
router.use('/products', productRoutes);
router.use('/rental-items', rentalItemRoutes);
router.use('/addresses', addressRoutes);
router.use('/cart', cartRoutes);
router.use('/orders', orderRoutes);
router.use('/rentals', rentalRoutes);
router.use('/reviews', reviewRoutes);
router.use('/payments', paymentRoutes);
router.use('/notifications', notificationRoutes);
router.use('/uploads', uploadRoutes);

export default router;
