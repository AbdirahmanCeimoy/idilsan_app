/**
 * Rental Item queries — SQL for the `rental_items` table.
 *
 * Mirrors product.queries.ts in shape but with rental-specific fields:
 *   - hourly/daily/weekly/monthly rates
 *   - deposit, late fee, grace period
 *   - operator requirements
 *   - quantity (how many identical items available)
 */
import { pool } from '../../config/database';
import { RentalItem, RentalCondition } from '../../types/database';

export interface CreateRentalItemInput {
  shopId: string;
  categoryId: string;
  name: string;
  slug: string;
  description?: string;
  images?: string[];
  hourlyRate?: number;
  dailyRate: number;
  weeklyRate?: number;
  monthlyRate?: number;
  deposit?: number;
  requiresOperator?: boolean;
  operatorFeePerDay?: number;
  quantity?: number;
  condition?: RentalCondition;
  specifications?: Record<string, unknown>;
  tags?: string[];
  deliveryAvailable?: boolean;
  deliveryFee?: number;
  rules?: string[];
  lateFeePerHour?: number;
  gracePeriodMinutes?: number;
}

export async function createRentalItem(
  input: CreateRentalItemInput
): Promise<RentalItem> {
  const result = await pool.query<RentalItem>(
    `INSERT INTO rental_items (
       shop_id, category_id, name, slug, description,
       images, hourly_rate, daily_rate, weekly_rate, monthly_rate,
       deposit, requires_operator, operator_fee_per_day, quantity,
       condition, specifications, tags,
       delivery_available, delivery_fee, rules,
       late_fee_per_hour, grace_period_minutes
     )
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10,
             $11, $12, $13, $14, $15, $16, $17, $18, $19, $20, $21, $22)
     RETURNING *`,
    [
      input.shopId,
      input.categoryId,
      input.name,
      input.slug,
      input.description ?? null,
      input.images ?? [],
      input.hourlyRate ?? null,
      input.dailyRate,
      input.weeklyRate ?? null,
      input.monthlyRate ?? null,
      input.deposit ?? 0,
      input.requiresOperator ?? false,
      input.operatorFeePerDay ?? null,
      input.quantity ?? 1,
      input.condition ?? 'good',
      input.specifications ? JSON.stringify(input.specifications) : null,
      input.tags ?? [],
      input.deliveryAvailable ?? false,
      input.deliveryFee ?? null,
      input.rules ?? [],
      input.lateFeePerHour ?? 5,
      input.gracePeriodMinutes ?? 60,
    ]
  );
  return result.rows[0];
}

export async function findRentalItemById(
  id: string
): Promise<RentalItem | null> {
  const result = await pool.query<RentalItem>(
    'SELECT * FROM rental_items WHERE id = $1 LIMIT 1',
    [id]
  );
  return result.rows[0] ?? null;
}

export async function findRentalItemWithOwner(
  id: string
): Promise<(RentalItem & { owner_id: string; shop_status: string }) | null> {
  const result = await pool.query<
    RentalItem & { owner_id: string; shop_status: string }
  >(
    `SELECT r.*, s.owner_id, s.status AS shop_status
     FROM rental_items r
     JOIN shops s ON s.id = r.shop_id
     WHERE r.id = $1
     LIMIT 1`,
    [id]
  );
  return result.rows[0] ?? null;
}

export interface ListRentalItemsOptions {
  categoryId?: string;
  shopId?: string;
  condition?: RentalCondition;
  minDaily?: number;
  maxDaily?: number;
  requiresOperator?: boolean;
  deliveryAvailable?: boolean;
  search?: string;
  page: number;
  limit: number;
  publicOnly: boolean;
}

export async function listRentalItems(opts: ListRentalItemsOptions) {
  const where: string[] = [];
  const params: unknown[] = [];

  if (opts.publicOnly) {
    where.push(`r.is_active = TRUE`);
    where.push(`s.status = 'approved'`);
  }
  if (opts.categoryId) {
    params.push(opts.categoryId);
    where.push(`r.category_id = $${params.length}`);
  }
  if (opts.shopId) {
    params.push(opts.shopId);
    where.push(`r.shop_id = $${params.length}`);
  }
  if (opts.condition) {
    params.push(opts.condition);
    where.push(`r.condition = $${params.length}`);
  }
  if (opts.minDaily != null) {
    params.push(opts.minDaily);
    where.push(`r.daily_rate >= $${params.length}`);
  }
  if (opts.maxDaily != null) {
    params.push(opts.maxDaily);
    where.push(`r.daily_rate <= $${params.length}`);
  }
  if (opts.requiresOperator !== undefined) {
    params.push(opts.requiresOperator);
    where.push(`r.requires_operator = $${params.length}`);
  }
  if (opts.deliveryAvailable !== undefined) {
    params.push(opts.deliveryAvailable);
    where.push(`r.delivery_available = $${params.length}`);
  }
  if (opts.search) {
    params.push(`%${opts.search}%`);
    where.push(`r.name ILIKE $${params.length}`);
  }

  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const offset = (opts.page - 1) * opts.limit;

  const countRes = await pool.query<{ total: string }>(
    `SELECT COUNT(*)::text AS total
     FROM rental_items r
     JOIN shops s ON s.id = r.shop_id
     ${whereSql}`,
    params
  );

  params.push(opts.limit);
  params.push(offset);

  const rowsRes = await pool.query<RentalItem>(
    `SELECT r.*
     FROM rental_items r
     JOIN shops s ON s.id = r.shop_id
     ${whereSql}
     ORDER BY r.created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );

  return { rows: rowsRes.rows, total: Number(countRes.rows[0].total) };
}

export interface UpdateRentalItemInput {
  name?: string;
  description?: string;
  images?: string[];
  hourlyRate?: number | null;
  dailyRate?: number;
  weeklyRate?: number | null;
  monthlyRate?: number | null;
  deposit?: number;
  requiresOperator?: boolean;
  operatorFeePerDay?: number | null;
  quantity?: number;
  condition?: RentalCondition;
  specifications?: Record<string, unknown> | null;
  tags?: string[];
  deliveryAvailable?: boolean;
  deliveryFee?: number | null;
  rules?: string[];
  lateFeePerHour?: number;
  gracePeriodMinutes?: number;
  isActive?: boolean;
  categoryId?: string;
}

export async function updateRentalItem(
  id: string,
  input: UpdateRentalItemInput
): Promise<RentalItem | null> {
  const sets: string[] = [];
  const params: unknown[] = [];

  const push = (col: string, value: unknown) => {
    params.push(value);
    sets.push(`${col} = $${params.length}`);
  };

  if (input.name !== undefined) push('name', input.name);
  if (input.description !== undefined) push('description', input.description);
  if (input.images !== undefined) push('images', input.images);
  if (input.hourlyRate !== undefined) push('hourly_rate', input.hourlyRate);
  if (input.dailyRate !== undefined) push('daily_rate', input.dailyRate);
  if (input.weeklyRate !== undefined) push('weekly_rate', input.weeklyRate);
  if (input.monthlyRate !== undefined) push('monthly_rate', input.monthlyRate);
  if (input.deposit !== undefined) push('deposit', input.deposit);
  if (input.requiresOperator !== undefined)
    push('requires_operator', input.requiresOperator);
  if (input.operatorFeePerDay !== undefined)
    push('operator_fee_per_day', input.operatorFeePerDay);
  if (input.quantity !== undefined) push('quantity', input.quantity);
  if (input.condition !== undefined) push('condition', input.condition);
  if (input.specifications !== undefined)
    push(
      'specifications',
      input.specifications ? JSON.stringify(input.specifications) : null
    );
  if (input.tags !== undefined) push('tags', input.tags);
  if (input.deliveryAvailable !== undefined)
    push('delivery_available', input.deliveryAvailable);
  if (input.deliveryFee !== undefined) push('delivery_fee', input.deliveryFee);
  if (input.rules !== undefined) push('rules', input.rules);
  if (input.lateFeePerHour !== undefined)
    push('late_fee_per_hour', input.lateFeePerHour);
  if (input.gracePeriodMinutes !== undefined)
    push('grace_period_minutes', input.gracePeriodMinutes);
  if (input.isActive !== undefined) push('is_active', input.isActive);
  if (input.categoryId !== undefined) push('category_id', input.categoryId);

  if (sets.length === 0) return findRentalItemById(id);

  params.push(id);
  const result = await pool.query<RentalItem>(
    `UPDATE rental_items SET ${sets.join(', ')} WHERE id = $${params.length} RETURNING *`,
    params
  );
  return result.rows[0] ?? null;
}

export async function deleteRentalItem(id: string): Promise<boolean> {
  const result = await pool.query('DELETE FROM rental_items WHERE id = $1', [
    id,
  ]);
  return (result.rowCount ?? 0) > 0;
}
