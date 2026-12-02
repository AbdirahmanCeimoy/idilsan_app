/**
 * Cart queries — SQL for the `cart_items` table.
 *
 * cart_items holds BOTH product and rental entries, enforced by DB:
 *   CHECK (
 *     (product_id IS NOT NULL AND rental_item_id IS NULL) OR
 *     (product_id IS NULL AND rental_item_id IS NOT NULL)
 *   )
 */
import { pool } from '../../config/database';

export interface CartItemRow {
  id: string;
  user_id: string;
  product_id: string | null;
  rental_item_id: string | null;
  quantity: number;
  rental_start_date: Date | null;
  rental_end_date: Date | null;
  created_at: Date;
  updated_at: Date;
}

/**
 * Enriched row joining the product/rental and its shop.
 * Exactly ONE of the product_* / rental_* field groups is non-null.
 */
export interface CartItemEnriched {
  cart_item_id: string;
  quantity: number;
  rental_start_date: Date | null;
  rental_end_date: Date | null;
  // Product fields
  product_id: string | null;
  product_name: string | null;
  product_price: string | null;
  product_unit: string | null;
  product_stock: number | null;
  product_images: string[] | null;
  product_is_active: boolean | null;
  // Rental fields
  rental_item_id: string | null;
  rental_name: string | null;
  rental_daily_rate: string | null;
  rental_deposit: string | null;
  rental_images: string[] | null;
  rental_is_active: boolean | null;
  // Shop fields
  shop_id: string;
  shop_name: string;
  shop_status: string;
}

export async function addProductToCart(input: {
  userId: string;
  productId: string;
  quantity: number;
}): Promise<CartItemRow> {
  const result = await pool.query<CartItemRow>(
    `INSERT INTO cart_items (user_id, product_id, quantity)
     VALUES ($1, $2, $3)
     RETURNING *`,
    [input.userId, input.productId, input.quantity]
  );
  return result.rows[0];
}

export async function addRentalToCart(input: {
  userId: string;
  rentalItemId: string;
  quantity: number;
  startDate: Date;
  endDate: Date;
}): Promise<CartItemRow> {
  const result = await pool.query<CartItemRow>(
    `INSERT INTO cart_items (
       user_id, rental_item_id, quantity,
       rental_start_date, rental_end_date
     )
     VALUES ($1, $2, $3, $4, $5)
     RETURNING *`,
    [
      input.userId,
      input.rentalItemId,
      input.quantity,
      input.startDate,
      input.endDate,
    ]
  );
  return result.rows[0];
}

export async function findExistingProductInCart(
  userId: string,
  productId: string
): Promise<CartItemRow | null> {
  const result = await pool.query<CartItemRow>(
    `SELECT * FROM cart_items
     WHERE user_id = $1 AND product_id = $2
     LIMIT 1`,
    [userId, productId]
  );
  return result.rows[0] ?? null;
}

export async function findCartItemById(
  id: string
): Promise<CartItemRow | null> {
  const result = await pool.query<CartItemRow>(
    'SELECT * FROM cart_items WHERE id = $1 LIMIT 1',
    [id]
  );
  return result.rows[0] ?? null;
}

export async function listCart(userId: string): Promise<CartItemEnriched[]> {
  const result = await pool.query<CartItemEnriched>(
    `SELECT
       ci.id AS cart_item_id,
       ci.quantity,
       ci.rental_start_date,
       ci.rental_end_date,
       p.id AS product_id,
       p.name AS product_name,
       p.price AS product_price,
       p.unit AS product_unit,
       p.stock AS product_stock,
       p.images AS product_images,
       p.is_active AS product_is_active,
       ri.id AS rental_item_id,
       ri.name AS rental_name,
       ri.daily_rate AS rental_daily_rate,
       ri.deposit AS rental_deposit,
       ri.images AS rental_images,
       ri.is_active AS rental_is_active,
       COALESCE(p.shop_id, ri.shop_id) AS shop_id,
       s.name AS shop_name,
       s.status AS shop_status
     FROM cart_items ci
     LEFT JOIN products p ON p.id = ci.product_id
     LEFT JOIN rental_items ri ON ri.id = ci.rental_item_id
     JOIN shops s ON s.id = COALESCE(p.shop_id, ri.shop_id)
     WHERE ci.user_id = $1
     ORDER BY s.name, ci.created_at`,
    [userId]
  );
  return result.rows;
}

export async function updateQuantity(
  id: string,
  quantity: number
): Promise<CartItemRow | null> {
  const result = await pool.query<CartItemRow>(
    `UPDATE cart_items SET quantity = $1 WHERE id = $2 RETURNING *`,
    [quantity, id]
  );
  return result.rows[0] ?? null;
}

export async function updateRentalDates(
  id: string,
  startDate: Date,
  endDate: Date
): Promise<CartItemRow | null> {
  const result = await pool.query<CartItemRow>(
    `UPDATE cart_items
       SET rental_start_date = $1, rental_end_date = $2
     WHERE id = $3
     RETURNING *`,
    [startDate, endDate, id]
  );
  return result.rows[0] ?? null;
}

export async function deleteCartItem(id: string): Promise<boolean> {
  const r = await pool.query('DELETE FROM cart_items WHERE id = $1', [id]);
  return (r.rowCount ?? 0) > 0;
}

export async function clearCart(userId: string): Promise<number> {
  const r = await pool.query('DELETE FROM cart_items WHERE user_id = $1', [
    userId,
  ]);
  return r.rowCount ?? 0;
}
