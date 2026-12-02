/**
 * Payment queries — SQL for the `payments` ledger.
 *
 * Every charge, refund, or failed attempt is a row here.
 * It is the source of truth for money movement; the order/rental tables
 * carry only a denormalized payment_status.
 */
import { pool } from '../../config/database';
import { PoolClient } from 'pg';

export interface PaymentRow {
  id: string;
  payment_number: string;
  user_id: string;
  order_id: string | null;
  rental_id: string | null;
  amount: string;
  commission: string;
  method: 'evc' | 'hormuud' | 'cash' | 'bank';
  status: 'pending' | 'completed' | 'failed' | 'refunded';
  external_reference: string | null;
  external_response: Record<string, unknown> | null;
  failure_reason: string | null;
  processed_at: Date | null;
  created_at: Date;
}

function generatePaymentNumber(): string {
  const now = new Date();
  const yyyy = now.getFullYear();
  const mm = String(now.getMonth() + 1).padStart(2, '0');
  const dd = String(now.getDate()).padStart(2, '0');
  const rand = Math.random().toString(36).substring(2, 7).toUpperCase();
  return `PAY-${yyyy}${mm}${dd}-${rand}`;
}

export async function createPayment(input: {
  userId: string;
  orderId?: string;
  rentalId?: string;
  amount: number;
  commission: number;
  method: PaymentRow['method'];
  externalReference?: string;
  externalResponse?: Record<string, unknown>;
}): Promise<PaymentRow> {
  const r = await pool.query<PaymentRow>(
    `INSERT INTO payments (
       payment_number, user_id, order_id, rental_id,
       amount, commission, method,
       external_reference, external_response
     )
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
     RETURNING *`,
    [
      generatePaymentNumber(),
      input.userId,
      input.orderId ?? null,
      input.rentalId ?? null,
      input.amount,
      input.commission,
      input.method,
      input.externalReference ?? null,
      input.externalResponse
        ? JSON.stringify(input.externalResponse)
        : null,
    ]
  );
  return r.rows[0];
}

export async function findPaymentById(
  id: string
): Promise<PaymentRow | null> {
  const r = await pool.query<PaymentRow>(
    'SELECT * FROM payments WHERE id = $1 LIMIT 1',
    [id]
  );
  return r.rows[0] ?? null;
}

export async function findPendingForOrder(
  orderId: string
): Promise<PaymentRow | null> {
  const r = await pool.query<PaymentRow>(
    `SELECT * FROM payments
     WHERE order_id = $1 AND status = 'pending'
     ORDER BY created_at DESC LIMIT 1`,
    [orderId]
  );
  return r.rows[0] ?? null;
}

export async function findPendingForRental(
  rentalId: string
): Promise<PaymentRow | null> {
  const r = await pool.query<PaymentRow>(
    `SELECT * FROM payments
     WHERE rental_id = $1 AND status = 'pending'
     ORDER BY created_at DESC LIMIT 1`,
    [rentalId]
  );
  return r.rows[0] ?? null;
}

export interface ListPaymentsOptions {
  userId?: string;
  shopId?: string; // via JOIN with order/rental
  status?: PaymentRow['status'];
  method?: PaymentRow['method'];
  page: number;
  limit: number;
}

export async function listPayments(opts: ListPaymentsOptions) {
  const where: string[] = [];
  const params: unknown[] = [];

  if (opts.userId) {
    params.push(opts.userId);
    where.push(`p.user_id = $${params.length}`);
  }
  if (opts.status) {
    params.push(opts.status);
    where.push(`p.status = $${params.length}`);
  }
  if (opts.method) {
    params.push(opts.method);
    where.push(`p.method = $${params.length}`);
  }
  // Shop filter — join through order/rental
  let joinSql = '';
  if (opts.shopId) {
    params.push(opts.shopId);
    joinSql = `
      LEFT JOIN orders o ON o.id = p.order_id
      LEFT JOIN rentals r ON r.id = p.rental_id`;
    where.push(
      `(o.shop_id = $${params.length} OR r.shop_id = $${params.length})`
    );
  }

  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const offset = (opts.page - 1) * opts.limit;

  const countRes = await pool.query<{ total: string }>(
    `SELECT COUNT(DISTINCT p.id)::text AS total
     FROM payments p ${joinSql} ${whereSql}`,
    params
  );
  params.push(opts.limit);
  params.push(offset);
  const rowsRes = await pool.query<PaymentRow>(
    `SELECT DISTINCT p.*
     FROM payments p ${joinSql} ${whereSql}
     ORDER BY p.created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );
  return { rows: rowsRes.rows, total: Number(countRes.rows[0].total) };
}

/**
 * Mark payment completed AND set the matching order/rental payment_status
 * = 'paid' (or 'fully_paid' for rental). Transactional.
 */
export async function markPaymentCompleted(
  paymentId: string,
  externalReference?: string,
  externalResponse?: Record<string, unknown>
): Promise<PaymentRow | null> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const payRes = await client.query<PaymentRow>(
      `UPDATE payments
         SET status = 'completed',
             processed_at = NOW(),
             external_reference = COALESCE($1, external_reference),
             external_response = COALESCE($2::jsonb, external_response)
       WHERE id = $3 AND status = 'pending'
       RETURNING *`,
      [
        externalReference ?? null,
        externalResponse ? JSON.stringify(externalResponse) : null,
        paymentId,
      ]
    );
    const payment = payRes.rows[0];
    if (!payment) {
      await client.query('ROLLBACK');
      return null;
    }

    if (payment.order_id) {
      await client.query(
        `UPDATE orders
           SET payment_status = 'paid',
               payment_reference = COALESCE($1, payment_reference)
         WHERE id = $2`,
        [payment.external_reference, payment.order_id]
      );
    }
    if (payment.rental_id) {
      await client.query(
        `UPDATE rentals SET payment_status = 'fully_paid' WHERE id = $1`,
        [payment.rental_id]
      );
    }

    await client.query('COMMIT');
    return payment;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

export async function updatePaymentExternalRef(
  paymentId: string,
  externalReference: string,
  externalResponse: Record<string, unknown>
): Promise<PaymentRow | null> {
  const r = await pool.query<PaymentRow>(
    `UPDATE payments
       SET external_reference = $1,
           external_response = $2::jsonb
     WHERE id = $3
     RETURNING *`,
    [externalReference, JSON.stringify(externalResponse), paymentId]
  );
  return r.rows[0] ?? null;
}

export async function markPaymentFailed(
  paymentId: string,
  reason: string
): Promise<PaymentRow | null> {
  const r = await pool.query<PaymentRow>(
    `UPDATE payments
       SET status = 'failed',
           failure_reason = $1,
           processed_at = NOW()
     WHERE id = $2 AND status = 'pending'
     RETURNING *`,
    [reason, paymentId]
  );
  return r.rows[0] ?? null;
}

export async function markPaymentRefunded(
  paymentId: string
): Promise<PaymentRow | null> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const payRes = await client.query<PaymentRow>(
      `UPDATE payments
         SET status = 'refunded', processed_at = NOW()
       WHERE id = $1 AND status = 'completed'
       RETURNING *`,
      [paymentId]
    );
    const payment = payRes.rows[0];
    if (!payment) {
      await client.query('ROLLBACK');
      return null;
    }
    if (payment.order_id) {
      await client.query(
        `UPDATE orders SET payment_status = 'refunded' WHERE id = $1`,
        [payment.order_id]
      );
    }
    if (payment.rental_id) {
      await client.query(
        `UPDATE rentals SET payment_status = 'refunded' WHERE id = $1`,
        [payment.rental_id]
      );
    }
    await client.query('COMMIT');
    return payment;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}
