/**
 * Rental (booking) queries — SQL for the `rentals` table.
 *
 * A Rental is the outcome of a rental cart checkout: a confirmed booking
 * with pricing frozen, dates fixed, and status that moves through pickup,
 * active use, return, final accounting.
 */
import { pool } from '../../config/database';
import {
  Rental,
  RentalStatus,
  RentalPaymentStatus,
  PaymentMethod,
} from '../../types/database';

export interface RentalDraft {
  customerId: string;
  shopId: string;
  itemId: string;
  itemName: string;
  quantity: number;
  startDate: Date;
  endDate: Date;
  durationDays: number;
  pricePerDay: number;
  rentalFee: number;
  deposit: number;
  operatorFee: number;
  deliveryFee: number;
  commission: number;
  total: number;
  paymentMethod: PaymentMethod | null;
  notes: string | null;
}

function generateRentalNumber(): string {
  const now = new Date();
  const yyyy = now.getFullYear();
  const mm = String(now.getMonth() + 1).padStart(2, '0');
  const dd = String(now.getDate()).padStart(2, '0');
  const rand = Math.random().toString(36).substring(2, 7).toUpperCase();
  return `RNT-${yyyy}${mm}${dd}-${rand}`;
}

/**
 * Create all rental rows in one transaction and remove their cart rows.
 * Rental items don't have a stock column — availability is enforced only
 * through rental_items.quantity at validation time (no row-level lock yet).
 */
export async function runRentalCheckout(input: {
  drafts: RentalDraft[];
  cartItemIdsToDelete: string[];
}): Promise<Rental[]> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const created: Rental[] = [];
    for (const d of input.drafts) {
      const r = await client.query<Rental>(
        `INSERT INTO rentals (
           rental_number, customer_id, shop_id, item_id, item_name,
           quantity, start_date, end_date, duration_days,
           price_per_day, rental_fee, deposit,
           operator_fee, delivery_fee, commission, total,
           payment_method, notes
         )
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18)
         RETURNING *`,
        [
          generateRentalNumber(),
          d.customerId,
          d.shopId,
          d.itemId,
          d.itemName,
          d.quantity,
          d.startDate,
          d.endDate,
          d.durationDays,
          d.pricePerDay,
          d.rentalFee,
          d.deposit,
          d.operatorFee,
          d.deliveryFee,
          d.commission,
          d.total,
          d.paymentMethod,
          d.notes,
        ]
      );
      created.push(r.rows[0]);
    }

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

export async function findRentalById(id: string): Promise<Rental | null> {
  const r = await pool.query<Rental>(
    'SELECT * FROM rentals WHERE id = $1 LIMIT 1',
    [id]
  );
  return r.rows[0] ?? null;
}

export interface ListRentalsOptions {
  customerId?: string;
  shopId?: string;
  status?: RentalStatus;
  paymentStatus?: RentalPaymentStatus;
  page: number;
  limit: number;
}

export async function listRentals(opts: ListRentalsOptions) {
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
    `SELECT COUNT(*)::text AS total FROM rentals ${whereSql}`,
    params
  );

  params.push(opts.limit);
  params.push(offset);

  const rowsRes = await pool.query<Rental>(
    `SELECT * FROM rentals
     ${whereSql}
     ORDER BY created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );
  return { rows: rowsRes.rows, total: Number(countRes.rows[0].total) };
}

export async function updateRentalStatus(
  id: string,
  status: RentalStatus,
  extras: {
    cancellationReason?: string | null;
    conditionPickup?: Record<string, unknown> | null;
    conditionReturn?: Record<string, unknown> | null;
    actualReturnDate?: Date | null;
    lateHours?: number | null;
    lateFee?: number | null;
    damageFee?: number | null;
    refundAmount?: number | null;
  } = {}
): Promise<Rental | null> {
  const sets: string[] = ['status = $1'];
  const params: unknown[] = [status];

  const push = (col: string, v: unknown) => {
    params.push(v);
    sets.push(`${col} = $${params.length}`);
  };

  if (extras.cancellationReason !== undefined) {
    push('cancellation_reason', extras.cancellationReason);
    sets.push(`cancelled_at = NOW()`);
  }
  if (extras.conditionPickup !== undefined)
    push(
      'condition_pickup',
      extras.conditionPickup ? JSON.stringify(extras.conditionPickup) : null
    );
  if (extras.conditionReturn !== undefined)
    push(
      'condition_return',
      extras.conditionReturn ? JSON.stringify(extras.conditionReturn) : null
    );
  if (extras.actualReturnDate !== undefined)
    push('actual_return_date', extras.actualReturnDate);
  if (extras.lateHours !== undefined) push('late_hours', extras.lateHours);
  if (extras.lateFee !== undefined) push('late_fee', extras.lateFee);
  if (extras.damageFee !== undefined) push('damage_fee', extras.damageFee);
  if (extras.refundAmount !== undefined)
    push('refund_amount', extras.refundAmount);

  params.push(id);
  const r = await pool.query<Rental>(
    `UPDATE rentals SET ${sets.join(', ')} WHERE id = $${params.length} RETURNING *`,
    params
  );
  return r.rows[0] ?? null;
}

export async function updateRentalPaymentStatus(
  id: string,
  status: RentalPaymentStatus
): Promise<Rental | null> {
  const r = await pool.query<Rental>(
    `UPDATE rentals SET payment_status = $1 WHERE id = $2 RETURNING *`,
    [status, id]
  );
  return r.rows[0] ?? null;
}

/**
 * Find all rentals whose end_date has passed but which are still 'active'
 * — used by a cron/job to mark them overdue.
 */
export async function findOverdueCandidates(): Promise<Rental[]> {
  const r = await pool.query<Rental>(
    `SELECT * FROM rentals
     WHERE status = 'active' AND end_date < NOW()`
  );
  return r.rows;
}
