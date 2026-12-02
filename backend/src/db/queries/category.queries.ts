/**
 * Category queries — SQL for the `categories` table.
 *
 * Categories are mostly read-only (seeded once).
 * Admin can create / update / deactivate categories.
 */
import { pool } from '../../config/database';
import { Category, CategoryType } from '../../types/database';

export async function listCategories(
  type?: CategoryType,
  activeOnly = true
): Promise<Category[]> {
  const where: string[] = [];
  const params: unknown[] = [];

  if (type) {
    params.push(type);
    where.push(`type = $${params.length}`);
  }
  if (activeOnly) {
    where.push(`is_active = TRUE`);
  }

  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const result = await pool.query<Category>(
    `SELECT * FROM categories
     ${whereSql}
     ORDER BY type, sort_order, name`,
    params
  );
  return result.rows;
}

export async function findCategoryById(id: string): Promise<Category | null> {
  const result = await pool.query<Category>(
    'SELECT * FROM categories WHERE id = $1 LIMIT 1',
    [id]
  );
  return result.rows[0] ?? null;
}

export async function findCategoryBySlug(
  slug: string
): Promise<Category | null> {
  const result = await pool.query<Category>(
    'SELECT * FROM categories WHERE slug = $1 LIMIT 1',
    [slug]
  );
  return result.rows[0] ?? null;
}

export interface CreateCategoryInput {
  name: string;
  slug: string;
  type: CategoryType;
  icon?: string;
  description?: string;
  sortOrder?: number;
}

export async function createCategory(
  input: CreateCategoryInput
): Promise<Category> {
  const result = await pool.query<Category>(
    `INSERT INTO categories (name, slug, type, icon, description, sort_order)
     VALUES ($1, $2, $3, $4, $5, $6)
     RETURNING *`,
    [
      input.name,
      input.slug,
      input.type,
      input.icon ?? null,
      input.description ?? null,
      input.sortOrder ?? 0,
    ]
  );
  return result.rows[0];
}

export async function setCategoryActive(
  id: string,
  isActive: boolean
): Promise<Category | null> {
  const result = await pool.query<Category>(
    `UPDATE categories SET is_active = $1 WHERE id = $2 RETURNING *`,
    [isActive, id]
  );
  return result.rows[0] ?? null;
}
