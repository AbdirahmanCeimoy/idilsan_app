/**
 * Review service — eligibility checks + aggregate updates.
 *
 * Rules:
 *   PRODUCTS
 *     - Customer must own the order
 *     - Order status must be 'delivered'
 *     - product_id must be in the order's items
 *     - Can only review each (order, product) pair ONCE
 *
 *   RENTALS
 *     - Customer must own the rental
 *     - Rental status must be 'completed' (or 'returned' — allow after return)
 *     - Can only review each rental ONCE
 *
 *   UPDATES / DELETES
 *     - Only the author can modify their review
 *     - 7-day edit window after creation
 *
 *   SHOP REPLY
 *     - Only the shop owner (vendor of that shop) may reply
 *     - One reply per review (overwrite)
 */
import { ApiError } from '../utils/apiError';
import * as reviewDb from '../db/queries/review.queries';
import * as orderDb from '../db/queries/order.queries';
import * as rentalDb from '../db/queries/rental.queries';
import * as shopDb from '../db/queries/shop.queries';
import * as notif from './notification.service';
import { UserRole } from '../types/database';

const EDIT_WINDOW_DAYS = 7;

function withinEditWindow(createdAt: Date): boolean {
  const ageMs = Date.now() - createdAt.getTime();
  const windowMs = EDIT_WINDOW_DAYS * 24 * 60 * 60 * 1000;
  return ageMs <= windowMs;
}

export interface CreateProductReviewInput {
  orderId: string;
  productId: string;
  rating: number;
  title?: string;
  comment?: string;
  images?: string[];
}

export async function createProductReview(
  userId: string,
  input: CreateProductReviewInput
) {
  const order = await orderDb.findOrderWithItems(input.orderId);
  if (!order) throw ApiError.notFound('Order not found');
  if (order.customer_id !== userId) throw ApiError.forbidden();
  if (order.status !== 'delivered') {
    throw ApiError.badRequest('Only delivered orders can be reviewed');
  }
  const inOrder = order.items.some((i) => i.product_id === input.productId);
  if (!inOrder) {
    throw ApiError.badRequest('That product was not part of this order');
  }

  const already = await reviewDb.hasReviewedProductForOrder(
    userId,
    input.orderId,
    input.productId
  );
  if (already) {
    throw ApiError.conflict('You have already reviewed this product on this order');
  }

  const created = await reviewDb.createProductReview({
    userId,
    shopId: order.shop_id,
    orderId: input.orderId,
    productId: input.productId,
    rating: input.rating,
    title: input.title,
    comment: input.comment,
    images: input.images,
  });

  // Notify vendor
  shopDb.findShopById(order.shop_id).then((shop) => {
    const prodName =
      order.items.find((i) => i.product_id === input.productId)?.product_name ??
      'your product';
    if (shop?.owner_id) {
      notif.emitNewReview(shop.owner_id, input.rating, prodName).catch(() => {});
    }
  });

  return created;
}

export interface CreateRentalReviewInput {
  rentalId: string;
  rating: number;
  title?: string;
  comment?: string;
  images?: string[];
}

export async function createRentalReview(
  userId: string,
  input: CreateRentalReviewInput
) {
  const rental = await rentalDb.findRentalById(input.rentalId);
  if (!rental) throw ApiError.notFound('Rental not found');
  if (rental.customer_id !== userId) throw ApiError.forbidden();
  if (rental.status !== 'completed' && rental.status !== 'returned') {
    throw ApiError.badRequest(
      'Only returned or completed rentals can be reviewed'
    );
  }

  const already = await reviewDb.hasReviewedRental(userId, input.rentalId);
  if (already) {
    throw ApiError.conflict('You have already reviewed this rental');
  }

  const created = await reviewDb.createRentalReview({
    userId,
    shopId: rental.shop_id,
    rentalId: input.rentalId,
    rentalItemId: rental.item_id,
    rating: input.rating,
    title: input.title,
    comment: input.comment,
    images: input.images,
  });

  // Notify vendor
  shopDb.findShopById(rental.shop_id).then((shop) => {
    if (shop?.owner_id) {
      notif
        .emitNewReview(shop.owner_id, input.rating, rental.item_name)
        .catch(() => {});
    }
  });

  return created;
}

export async function listPublic(opts: {
  productId?: string;
  rentalItemId?: string;
  shopId?: string;
  minRating?: number;
  page: number;
  limit: number;
}) {
  return reviewDb.listReviews(opts);
}

export async function listMine(
  userId: string,
  page: number,
  limit: number
) {
  return reviewDb.listReviews({ userId, page, limit });
}

export async function getOne(id: string) {
  const rev = await reviewDb.findReviewById(id);
  if (!rev) throw ApiError.notFound('Review not found');
  return rev;
}

export interface UpdateReviewInput {
  rating?: number;
  title?: string | null;
  comment?: string | null;
  images?: string[];
}

export async function update(
  userId: string,
  id: string,
  input: UpdateReviewInput
) {
  const rev = await reviewDb.findReviewById(id);
  if (!rev) throw ApiError.notFound('Review not found');
  if (rev.user_id !== userId) throw ApiError.forbidden();
  if (!withinEditWindow(rev.created_at)) {
    throw ApiError.badRequest(
      `Reviews can only be edited within ${EDIT_WINDOW_DAYS} days`
    );
  }
  const updated = await reviewDb.updateReview(id, input);
  if (!updated) throw ApiError.internal();
  return updated;
}

export async function remove(
  userId: string,
  userRole: UserRole,
  id: string
) {
  const rev = await reviewDb.findReviewById(id);
  if (!rev) throw ApiError.notFound('Review not found');
  if (rev.user_id !== userId && userRole !== 'admin') {
    throw ApiError.forbidden();
  }
  const ok = await reviewDb.deleteReview(id);
  if (!ok) throw ApiError.internal();
}

export async function markHelpful(id: string) {
  const r = await reviewDb.incrementHelpful(id);
  if (!r) throw ApiError.notFound('Review not found');
  return r;
}

export async function shopReply(
  userId: string,
  userRole: UserRole,
  id: string,
  reply: string
) {
  const rev = await reviewDb.findReviewById(id);
  if (!rev) throw ApiError.notFound('Review not found');

  if (userRole === 'admin') {
    const r = await reviewDb.setShopReply(id, reply);
    if (!r) throw ApiError.internal();
    return r;
  }
  if (userRole !== 'vendor') {
    throw ApiError.forbidden('Only the shop owner can reply');
  }
  const shop = await shopDb.findShopByOwnerId(userId);
  if (!shop || shop.id !== rev.shop_id) {
    throw ApiError.forbidden('You do not own this shop');
  }
  const r = await reviewDb.setShopReply(id, reply);
  if (!r) throw ApiError.internal();
  return r;
}
