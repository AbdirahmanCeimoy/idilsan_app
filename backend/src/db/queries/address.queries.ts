/**
 * Address queries — SQL for the `addresses` table.
 * Delivery addresses; each user may have many but only one default.
 */
import { pool } from '../../config/database';
import { Address } from '../../types/database';

export interface CreateAddressInput {
  userId: string;
  label: string;
  city: string;
  district?: string;
  street?: string;
  landmark?: string;
  latitude?: number;
  longitude?: number;
  isDefault?: boolean;
}

export async function createAddress(input: CreateAddressInput): Promise<Address> {
  const result = await pool.query<Address>(
    `INSERT INTO addresses (
       user_id, label, city, district, street, landmark,
       latitude, longitude, is_default
     )
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
     RETURNING *`,
    [
      input.userId,
      input.label,
      input.city,
      input.district ?? null,
      input.street ?? null,
      input.landmark ?? null,
      input.latitude ?? null,
      input.longitude ?? null,
      input.isDefault ?? false,
    ]
  );
  return result.rows[0];
}

export async function listUserAddresses(userId: string): Promise<Address[]> {
  const result = await pool.query<Address>(
    `SELECT * FROM addresses
     WHERE user_id = $1
     ORDER BY is_default DESC, created_at DESC`,
    [userId]
  );
  return result.rows;
}

export async function findAddressById(id: string): Promise<Address | null> {
  const result = await pool.query<Address>(
    'SELECT * FROM addresses WHERE id = $1 LIMIT 1',
    [id]
  );
  return result.rows[0] ?? null;
}

export async function countUserAddresses(userId: string): Promise<number> {
  const result = await pool.query<{ total: string }>(
    'SELECT COUNT(*)::text AS total FROM addresses WHERE user_id = $1',
    [userId]
  );
  return Number(result.rows[0].total);
}

export interface UpdateAddressInput {
  label?: string;
  city?: string;
  district?: string | null;
  street?: string | null;
  landmark?: string | null;
  latitude?: number | null;
  longitude?: number | null;
}

export async function updateAddress(
  id: string,
  input: UpdateAddressInput
): Promise<Address | null> {
  const sets: string[] = [];
  const params: unknown[] = [];

  const push = (col: string, v: unknown) => {
    params.push(v);
    sets.push(`${col} = $${params.length}`);
  };

  if (input.label !== undefined) push('label', input.label);
  if (input.city !== undefined) push('city', input.city);
  if (input.district !== undefined) push('district', input.district);
  if (input.street !== undefined) push('street', input.street);
  if (input.landmark !== undefined) push('landmark', input.landmark);
  if (input.latitude !== undefined) push('latitude', input.latitude);
  if (input.longitude !== undefined) push('longitude', input.longitude);

  if (sets.length === 0) return findAddressById(id);

  params.push(id);
  const result = await pool.query<Address>(
    `UPDATE addresses SET ${sets.join(', ')} WHERE id = $${params.length} RETURNING *`,
    params
  );
  return result.rows[0] ?? null;
}

export async function deleteAddress(id: string): Promise<boolean> {
  const result = await pool.query('DELETE FROM addresses WHERE id = $1', [id]);
  return (result.rowCount ?? 0) > 0;
}

/**
 * Set this address as the default and clear is_default on all others
 * belonging to the same user, atomically.
 */
export async function setAsDefault(
  userId: string,
  addressId: string
): Promise<Address | null> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query(
      'UPDATE addresses SET is_default = FALSE WHERE user_id = $1',
      [userId]
    );
    const r = await client.query<Address>(
      `UPDATE addresses SET is_default = TRUE
       WHERE id = $1 AND user_id = $2
       RETURNING *`,
      [addressId, userId]
    );
    await client.query('COMMIT');
    return r.rows[0] ?? null;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}
