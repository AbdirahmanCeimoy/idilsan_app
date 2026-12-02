/**
 * Review queries — SQL for the `reviews` table + aggregate recalculation
 * on the product/rental_item/shop rows those reviews point at.
 *
 * One review row is polymorphic: it links either a product (via order_id +
 * product_id) OR a rental_item (via rental_id + rental_item_id).
 */
import { pool } from '../../config/database';
import { PoolClient } from 'pg';

export interface ReviewRow {
  id: string;
  user_id: string;
  shop_id: string;
  order_id: string | null;
  rental_id: string | null;
  product_id: string | null;
  rental_item_id: string | null;
  rating: number;
  title: string | null;
  comment: string | null;
  images: string[];
  is_verified: boolean;
  helpful_count: number;
  shop_reply: string | null;
  shop_reply_at: Date | null;
  created_at: Date;
  updated_at: Date;
}

export async function findReviewById(
  id: string
): Promise<ReviewRow | null> {
  const r = await pool.query<ReviewRow>(
    'SELECT * FROM reviews WHERE id = $1 LIMIT 1',
    [id]
  );
  return r.rows[0] ?? null;
}

export async function hasReviewedProductForOrder(
  userId: string,
  orderId: string,
  productId: string
): Promise<boolean> {
  const r = await pool.query(
    `SELECT 1 FROM reviews
     WHERE user_id = $1 AND order_id = $2 AND product_id = $3
     LIMIT 1`,
    [userId, orderId, productId]
  );
  return (r.rowCount ?? 0) > 0;
}

export async function hasReviewedRental(
  userId: string,
  rentalId: string
): Promise<boolean> {
  const r = await pool.query(
    `SELECT 1 FROM reviews WHERE user_id = $1 AND rental_id = $2 LIMIT 1`,
    [userId, rentalId]
  );
  return (r.rowCount ?? 0) > 0;
}

interface CreateProductReviewInput {
  userId: string;
  shopId: string;
  orderId: string;
  productId: string;
  rating: number;
  title?: string;
  comment?: string;
  images?: string[];
}

interface CreateRentalReviewInput {
  userId: string;
  shopId: string;
  rentalId: string;
  rentalItemId: string;
  rating: number;
  title?: string;
  comment?: string;
  images?: string[];
}

export async function createProductReview(
  input: CreateProductReviewInput
): Promise<ReviewRow> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const r = await client.query<ReviewRow>(
      `INSERT INTO reviews (
         user_id, shop_id, order_id, product_id,
         rating, title, comment, images, is_verified
       )
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, TRUE)
       RETURNING *`,
      [
        input.userId,
        input.shopId,
        input.orderId,
        input.productId,
        input.rating,
        input.title ?? null,
        input.comment ?? null,
        input.images ?? [],
      ]
    );
    await recalcProductRating(client, input.productId);
    await recalcShopRating(client, input.shopId);
    await client.query('COMMIT');
    return r.rows[0];
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

export async function createRentalReview(
  input: CreateRentalReviewInput
): Promise<ReviewRow> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const r = await client.query<ReviewRow>(
      `INSERT INTO reviews (
         user_id, shop_id, rental_id, rental_item_id,
         rating, title, comment, images, is_verified
       )
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, TRUE)
       RETURNING *`,
      [
        input.userId,
        input.shopId,
        input.rentalId,
        input.rentalItemId,
        input.rating,
        input.title ?? null,
        input.comment ?? null,
        input.images ?? [],
      ]
    );
    await recalcRentalItemRating(client, input.rentalItemId);
    await recalcShopRating(client, input.shopId);
    await client.query('COMMIT');
    return r.rows[0];
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

export async function updateReview(
  id: string,
  input: { rating?: number; title?: string | null; comment?: string | null; images?: string[] }
): Promise<ReviewRow | null> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const sets: string[] = [];
    const params: unknown[] = [];
    const push = (col: string, v: unknown) => {
      params.push(v);
      sets.push(`${col} = $${params.length}`);
    };
    if (input.rating !== undefined) push('rating', input.rating);
    if (input.title !== undefined) push('title', input.title);
    if (input.comment !== undefined) push('comment', input.comment);
    if (input.images !== undefined) push('images', input.images);

    if (sets.length === 0) {
      await client.query('ROLLBACK');
      return findReviewById(id);
    }

    params.push(id);
    const r = await client.query<ReviewRow>(
      `UPDATE reviews SET ${sets.join(', ')} WHERE id = $${params.length} RETURNING *`,
      params
    );
    const updated = r.rows[0];
    if (!updated) {
      await client.query('ROLLBACK');
      return null;
    }

    if (updated.product_id) {
      await recalcProductRating(client, updated.product_id);
    }
    if (updated.rental_item_id) {
      await recalcRentalItemRating(client, updated.rental_item_id);
    }
    await recalcShopRating(client, updated.shop_id);

    await client.query('COMMIT');
    return updated;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

export async function deleteReview(id: string): Promise<boolean> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const existing = await client.query<ReviewRow>(
      'SELECT * FROM reviews WHERE id = $1 LIMIT 1',
      [id]
    );
    const rev = existing.rows[0];
    if (!rev) {
      await client.query('ROLLBACK');
      return false;
    }
    await client.query('DELETE FROM reviews WHERE id = $1', [id]);
    if (rev.product_id) await recalcProductRating(client, rev.product_id);
    if (rev.rental_item_id)
      await recalcRentalItemRating(client, rev.rental_item_id);
    await recalcShopRating(client, rev.shop_id);
    await client.query('COMMIT');
    return true;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

export async function incrementHelpful(id: string): Promise<ReviewRow | null> {
  const r = await pool.query<ReviewRow>(
    `UPDATE reviews SET helpful_count = helpful_count + 1
     WHERE id = $1 RETURNING *`,
    [id]
  );
  return r.rows[0] ?? null;
}

export async function setShopReply(
  id: string,
  reply: string
): Promise<ReviewRow | null> {
  const r = await pool.query<ReviewRow>(
    `UPDATE reviews
       SET shop_reply = $1, shop_reply_at = NOW()
     WHERE id = $2
     RETURNING *`,
    [reply, id]
  );
  return r.rows[0] ?? null;
}

// ============================================================
// LISTINGS
// ============================================================

export interface ListReviewsOptions {
  productId?: string;
  rentalItemId?: string;
  shopId?: string;
  userId?: string;
  minRating?: number;
  page: number;
  limit: number;
}

export async function listReviews(opts: ListReviewsOptions) {
  const where: string[] = [];
  const params: unknown[] = [];

  if (opts.productId) {
    params.push(opts.productId);
    where.push(`product_id = $${params.length}`);
  }
  if (opts.rentalItemId) {
    params.push(opts.rentalItemId);
    where.push(`rental_item_id = $${params.length}`);
  }
  if (opts.shopId) {
    params.push(opts.shopId);
    where.push(`shop_id = $${params.length}`);
  }
  if (opts.userId) {
    params.push(opts.userId);
    where.push(`user_id = $${params.length}`);
  }
  if (opts.minRating != null) {
    params.push(opts.minRating);
    where.push(`rating >= $${params.length}`);
  }

  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const offset = (opts.page - 1) * opts.limit;

  const countRes = await pool.query<{ total: string }>(
    `SELECT COUNT(*)::text AS total FROM reviews ${whereSql}`,
    params
  );
  params.push(opts.limit);
  params.push(offset);
  const rowsRes = await pool.query<ReviewRow>(
    `SELECT * FROM reviews
     ${whereSql}
     ORDER BY created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );
  return { rows: rowsRes.rows, total: Number(countRes.rows[0].total) };
}

// ============================================================
// AGGREGATES — called inside the same transaction as a mutation
// ============================================================

async function recalcProductRating(client: PoolClient, productId: string) {
  await client.query(
    `UPDATE products
       SET rating = COALESCE(
             (SELECT ROUND(AVG(rating)::numeric, 2) FROM reviews WHERE product_id = $1),
             0
           ),
           total_reviews = (SELECT COUNT(*) FROM reviews WHERE product_id = $1)
     WHERE id = $1`,
    [productId]
  );
}

async function recalcRentalItemRating(client: PoolClient, itemId: string) {
  await client.query(
    `UPDATE rental_items
       SET rating = COALESCE(
             (SELECT ROUND(AVG(rating)::numeric, 2) FROM reviews WHERE rental_item_id = $1),
             0
           )
     WHERE id = $1`,
    [itemId]
  );
}

async function recalcShopRating(client: PoolClient, shopId: string) {
  await client.query(
    `UPDATE shops
       SET rating = COALESCE(
             (SELECT ROUND(AVG(rating)::numeric, 2) FROM reviews WHERE shop_id = $1),
             0
           ),
           total_reviews = (SELECT COUNT(*) FROM reviews WHERE shop_id = $1)
     WHERE id = $1`,
    [shopId]
  );
}
