/**
 * Shop queries — Direct SQL to the `shops` table.
 *
 * Why this layer exists:
 *   Service code is written in TypeScript business logic, not SQL.
 *   Keeping SQL here means you can switch to an ORM (Prisma, Drizzle)
 *   or Supabase client by rewriting ONLY this file.
 */
import { pool } from '../../config/database';
import { Shop, ShopStatus } from '../../types/database';

export interface CreateShopInput {
  ownerId: string;
  name: string;
  slug: string;
  phone: string;
  city: string;
  description?: string;
  whatsapp?: string;
  email?: string;
  district?: string;
  street?: string;
  latitude?: number;
  longitude?: number;
}

export async function createShop(input: CreateShopInput): Promise<Shop> {
  const result = await pool.query<Shop>(
    `INSERT INTO shops (
       owner_id, name, slug, phone, city,
       description, whatsapp, email, district, street,
       latitude, longitude
     )
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)
     RETURNING *`,
    [
      input.ownerId,
      input.name,
      input.slug,
      input.phone,
      input.city,
      input.description ?? null,
      input.whatsapp ?? null,
      input.email ?? null,
      input.district ?? null,
      input.street ?? null,
      input.latitude ?? null,
      input.longitude ?? null,
    ]
  );
  return result.rows[0];
}

export async function findShopById(id: string): Promise<Shop | null> {
  const result = await pool.query<Shop>(
    'SELECT * FROM shops WHERE id = $1 LIMIT 1',
    [id]
  );
  return result.rows[0] ?? null;
}

export async function findShopByOwnerId(ownerId: string): Promise<Shop | null> {
  const result = await pool.query<Shop>(
    'SELECT * FROM shops WHERE owner_id = $1 LIMIT 1',
    [ownerId]
  );
  return result.rows[0] ?? null;
}

export async function findShopBySlug(slug: string): Promise<Shop | null> {
  const result = await pool.query<Shop>(
    'SELECT * FROM shops WHERE slug = $1 LIMIT 1',
    [slug]
  );
  return result.rows[0] ?? null;
}

export interface ListShopsOptions {
  status?: ShopStatus;
  city?: string;
  page: number;
  limit: number;
}

export async function listShops(
  opts: ListShopsOptions
): Promise<{ rows: Shop[]; total: number }> {
  const where: string[] = [];
  const params: unknown[] = [];

  if (opts.status) {
    params.push(opts.status);
    where.push(`status = $${params.length}`);
  }
  if (opts.city) {
    params.push(opts.city);
    where.push(`city ILIKE $${params.length}`);
  }

  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const offset = (opts.page - 1) * opts.limit;

  const countRes = await pool.query<{ total: string }>(
    `SELECT COUNT(*)::text AS total FROM shops ${whereSql}`,
    params
  );

  params.push(opts.limit);
  params.push(offset);

  const rowsRes = await pool.query<Shop>(
    `SELECT * FROM shops
     ${whereSql}
     ORDER BY created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );

  return {
    rows: rowsRes.rows,
    total: Number(countRes.rows[0].total),
  };
}

export async function updateShopStatus(
  id: string,
  status: ShopStatus,
  rejectionReason?: string | null
): Promise<Shop | null> {
  const approvedAt = status === 'approved' ? 'NOW()' : 'NULL';
  const result = await pool.query<Shop>(
    `UPDATE shops
       SET status = $1,
           rejection_reason = $2,
           approved_at = ${approvedAt}
     WHERE id = $3
     RETURNING *`,
    [status, rejectionReason ?? null, id]
  );
  return result.rows[0] ?? null;
}

export async function updateUserRole(
  userId: string,
  role: 'customer' | 'vendor' | 'admin'
): Promise<void> {
  await pool.query(`UPDATE users SET role = $1 WHERE id = $2`, [role, userId]);
}
