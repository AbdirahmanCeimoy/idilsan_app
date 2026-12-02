/**
 * Order queries — SQL for `orders` + `order_items`.
 *
 * Checkout is multi-step and transactional, so we expose both:
 *   - low-level per-row helpers (createOrder, insertOrderItem, decrementStock)
 *   - a high-level `runCheckout` which wraps them in a single transaction
 * The service layer decides what shape of order(s) to create and then
 * calls runCheckout; this file knows only SQL.
 */
import { pool } from '../../config/database';
import { Order, OrderStatus, PaymentStatus, PaymentMethod } from '../../types/database';

export interface OrderItemRow {
  id: string;
  order_id: string;
  product_id: string;
  product_name: string;
  unit_price: string;
  quantity: number;
  subtotal: string;
  created_at: Date;
}

export interface OrderWithItems extends Order {
  items: OrderItemRow[];
}

/**
 * Shape used by the service to tell runCheckout what orders to create.
 */
export interface OrderDraft {
  customerId: string;
  shopId: string;
  deliveryAddressId: string | null;
  paymentMethod: PaymentMethod | null;
  notes: string | null;
  subtotal: number;
  deliveryFee: number;
  commission: number;
  total: number;
  items: Array<{
    productId: string;
    productName: string;
    unitPrice: number;
    quantity: number;
  }>;
}

/**
 * ORD-20261128-ABCDE: date + short random suffix.
 */
function generateOrderNumber(): string {
  const now = new Date();
  const yyyy = now.getFullYear();
  const mm = String(now.getMonth() + 1).padStart(2, '0');
  const dd = String(now.getDate()).padStart(2, '0');
  const rand = Math.random().toString(36).substring(2, 7).toUpperCase();
  return `ORD-${yyyy}${mm}${dd}-${rand}`;
}

/**
 * Create the orders, their items, decrement stock, remove the cart items,
 * all in a single transaction. Any error → everything rolls back.
 */
export async function runCheckout(input: {
  drafts: OrderDraft[];
  cartItemIdsToDelete: string[];
}): Promise<Order[]> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const created: Order[] = [];

    for (const d of input.drafts) {
      // Insert order
      const orderRes = await client.query<Order>(
        `INSERT INTO orders (
           order_number, customer_id, shop_id,
           subtotal, delivery_fee, commission, total,
           payment_method, delivery_address_id, notes
         )
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
         RETURNING *`,
        [
          generateOrderNumber(),
          d.customerId,
          d.shopId,
          d.subtotal,
          d.deliveryFee,
          d.commission,
          d.total,
          d.paymentMethod,
          d.deliveryAddressId,
          d.notes,
        ]
      );
      const order = orderRes.rows[0];

      // Insert items + decrement stock
      for (const item of d.items) {
        await client.query(
          `INSERT INTO order_items (
             order_id, product_id, product_name, unit_price, quantity, subtotal
           )
           VALUES ($1, $2, $3, $4, $5, $6)`,
          [
            order.id,
            item.productId,
            item.productName,
            item.unitPrice,
            item.quantity,
            item.unitPrice * item.quantity,
          ]
        );

        const stockRes = await client.query(
          `UPDATE products SET stock = stock - $1
           WHERE id = $2 AND stock >= $1
           RETURNING stock`,
          [item.quantity, item.productId]
        );
        if (stockRes.rowCount === 0) {
          throw new Error(
            `Product "${item.productName}" stock changed; please retry`
          );
        }
      }

      created.push(order);
    }

    // Clear the checked-out cart items
    if (input.cartItemIdsToDelete.length > 0) {
      await client.query(
        `DELETE FROM cart_items WHERE id = ANY($1::uuid[])`,
        [input.cartItemIdsToDelete]
      );
    }

    await client.query('COMMIT');
    return created;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

export async function findOrderWithItems(
  id: string
): Promise<OrderWithItems | null> {
  const orderRes = await pool.query<Order>(
    'SELECT * FROM orders WHERE id = $1 LIMIT 1',
    [id]
  );
  const order = orderRes.rows[0];
  if (!order) return null;

  const itemsRes = await pool.query<OrderItemRow>(
    'SELECT * FROM order_items WHERE order_id = $1 ORDER BY created_at',
    [id]
  );
  return { ...order, items: itemsRes.rows };
}

export interface ListOrdersOptions {
  customerId?: string;
  shopId?: string;
  status?: OrderStatus;
  paymentStatus?: PaymentStatus;
  page: number;
  limit: number;
}

export async function listOrders(opts: ListOrdersOptions) {
  const where: string[] = [];
  const params: unknown[] = [];

  if (opts.customerId) {
    params.push(opts.customerId);
    where.push(`customer_id = $${params.length}`);
  }
  if (opts.shopId) {
    params.push(opts.shopId);
    where.push(`shop_id = $${params.length}`);
  }
  if (opts.status) {
    params.push(opts.status);
    where.push(`status = $${params.length}`);
  }
  if (opts.paymentStatus) {
    params.push(opts.paymentStatus);
    where.push(`payment_status = $${params.length}`);
  }

  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const offset = (opts.page - 1) * opts.limit;

  const countRes = await pool.query<{ total: string }>(
    `SELECT COUNT(*)::text AS total FROM orders ${whereSql}`,
    params
  );

  params.push(opts.limit);
  params.push(offset);

  const rowsRes = await pool.query<Order>(
    `SELECT * FROM orders
     ${whereSql}
     ORDER BY created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );

  return { rows: rowsRes.rows, total: Number(countRes.rows[0].total) };
}

export async function updateOrderStatus(
  id: string,
  status: OrderStatus,
  extras: { cancellationReason?: string | null } = {}
): Promise<Order | null> {
  const sets = ['status = $1'];
  const params: unknown[] = [status];

  if (status === 'cancelled') {
    params.push(extras.cancellationReason ?? null);
    sets.push(`cancellation_reason = $${params.length}`);
    sets.push(`cancelled_at = NOW()`);
  }
  if (status === 'delivered') {
    sets.push(`delivered_at = NOW()`);
  }

  params.push(id);
  const r = await pool.query<Order>(
    `UPDATE orders SET ${sets.join(', ')} WHERE id = $${params.length} RETURNING *`,
    params
  );
  return r.rows[0] ?? null;
}

export async function updatePaymentStatus(
  id: string,
  status: PaymentStatus,
  reference?: string
): Promise<Order | null> {
  const r = await pool.query<Order>(
    `UPDATE orders
       SET payment_status = $1,
           payment_reference = COALESCE($2, payment_reference)
     WHERE id = $3
     RETURNING *`,
    [status, reference ?? null, id]
  );
  return r.rows[0] ?? null;
}

/**
 * When a non-delivered order is cancelled, give the stock back.
 */
export async function restoreStockForOrder(orderId: string): Promise<void> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const items = await client.query<OrderItemRow>(
      'SELECT product_id, quantity FROM order_items WHERE order_id = $1',
      [orderId]
    );
    for (const it of items.rows) {
      await client.query(
        'UPDATE products SET stock = stock + $1 WHERE id = $2',
        [it.quantity, it.product_id]
      );
    }
    await client.query('COMMIT');
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}
