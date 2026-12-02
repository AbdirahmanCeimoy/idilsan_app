/**
 * Product queries — SQL for the `products` table.
 *
 * Note: Public listings should JOIN shops to enforce "approved shops only"
 * — the condition lives here so we don't repeat it in every caller.
 */
import { pool } from '../../config/database';
import { Product, ProductCondition } from '../../types/database';

export interface CreateProductInput {
  shopId: string;
  categoryId: string;
  name: string;
  slug: string;
  description?: string;
  images?: string[];
  price: number;
  originalPrice?: number;
  unit: string;
  stock?: number;
  minOrder?: number;
  condition?: ProductCondition;
  specifications?: Record<string, unknown>;
  tags?: string[];
}

export async function createProduct(
  input: CreateProductInput
): Promise<Product> {
  const result = await pool.query<Product>(
    `INSERT INTO products (
       shop_id, category_id, name, slug, description,
       images, price, original_price, unit, stock,
       min_order, condition, specifications, tags
     )
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14)
     RETURNING *`,
    [
      input.shopId,
      input.categoryId,
      input.name,
      input.slug,
      input.description ?? null,
      input.images ?? [],
      input.price,
      input.originalPrice ?? null,
      input.unit,
      input.stock ?? 0,
      input.minOrder ?? 1,
      input.condition ?? 'new',
      input.specifications ? JSON.stringify(input.specifications) : null,
      input.tags ?? [],
    ]
  );
  return result.rows[0];
}

export async function findProductById(id: string): Promise<Product | null> {
  const result = await pool.query<Product>(
    'SELECT * FROM products WHERE id = $1 LIMIT 1',
    [id]
  );
  return result.rows[0] ?? null;
}

/**
 * Find a product AND its shop owner — used for authorization checks:
 * "is the caller the owner of the shop that owns this product?"
 */
export async function findProductWithOwner(
  id: string
): Promise<(Product & { owner_id: string; shop_status: string }) | null> {
  const result = await pool.query<
    Product & { owner_id: string; shop_status: string }
  >(
    `SELECT p.*, s.owner_id, s.status AS shop_status
     FROM products p
     JOIN shops s ON s.id = p.shop_id
     WHERE p.id = $1
     LIMIT 1`,
    [id]
  );
  return result.rows[0] ?? null;
}

export interface ListProductsOptions {
  categoryId?: string;
  shopId?: string;
  condition?: ProductCondition;
  minPrice?: number;
  maxPrice?: number;
  search?: string;
  page: number;
  limit: number;
  /**
   * publicOnly: restrict to active products in approved shops.
   */
  publicOnly: boolean;
}

export async function listProducts(opts: ListProductsOptions) {
  const where: string[] = [];
  const params: unknown[] = [];

  if (opts.publicOnly) {
    where.push(`p.is_active = TRUE`);
    where.push(`s.status = 'approved'`);
  }
  if (opts.categoryId) {
    params.push(opts.categoryId);
    where.push(`p.category_id = $${params.length}`);
  }
  if (opts.shopId) {
    params.push(opts.shopId);
    where.push(`p.shop_id = $${params.length}`);
  }
  if (opts.condition) {
    params.push(opts.condition);
    where.push(`p.condition = $${params.length}`);
  }
  if (opts.minPrice != null) {
    params.push(opts.minPrice);
    where.push(`p.price >= $${params.length}`);
  }
  if (opts.maxPrice != null) {
    params.push(opts.maxPrice);
    where.push(`p.price <= $${params.length}`);
  }
  if (opts.search) {
    params.push(`%${opts.search}%`);
    where.push(`p.name ILIKE $${params.length}`);
  }

  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const offset = (opts.page - 1) * opts.limit;

  const countRes = await pool.query<{ total: string }>(
    `SELECT COUNT(*)::text AS total
     FROM products p
     JOIN shops s ON s.id = p.shop_id
     ${whereSql}`,
    params
  );

  params.push(opts.limit);
  params.push(offset);

  const rowsRes = await pool.query<Product>(
    `SELECT p.*
     FROM products p
     JOIN shops s ON s.id = p.shop_id
     ${whereSql}
     ORDER BY p.created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );

  return { rows: rowsRes.rows, total: Number(countRes.rows[0].total) };
}

export interface UpdateProductInput {
  name?: string;
  description?: string;
  images?: string[];
  price?: number;
  originalPrice?: number | null;
  unit?: string;
  stock?: number;
  minOrder?: number;
  condition?: ProductCondition;
  specifications?: Record<string, unknown> | null;
  tags?: string[];
  isActive?: boolean;
  categoryId?: string;
}

export async function updateProduct(
  id: string,
  input: UpdateProductInput
): Promise<Product | null> {
  const sets: string[] = [];
  const params: unknown[] = [];

  const push = (col: string, value: unknown) => {
    params.push(value);
    sets.push(`${col} = $${params.length}`);
  };

  if (input.name !== undefined) push('name', input.name);
  if (input.description !== undefined) push('description', input.description);
  if (input.images !== undefined) push('images', input.images);
  if (input.price !== undefined) push('price', input.price);
  if (input.originalPrice !== undefined)
    push('original_price', input.originalPrice);
  if (input.unit !== undefined) push('unit', input.unit);
  if (input.stock !== undefined) push('stock', input.stock);
  if (input.minOrder !== undefined) push('min_order', input.minOrder);
  if (input.condition !== undefined) push('condition', input.condition);
  if (input.specifications !== undefined)
    push(
      'specifications',
      input.specifications ? JSON.stringify(input.specifications) : null
    );
  if (input.tags !== undefined) push('tags', input.tags);
  if (input.isActive !== undefined) push('is_active', input.isActive);
  if (input.categoryId !== undefined) push('category_id', input.categoryId);

  if (sets.length === 0) return findProductById(id);

  params.push(id);
  const result = await pool.query<Product>(
    `UPDATE products SET ${sets.join(', ')} WHERE id = $${params.length} RETURNING *`,
    params
  );
  return result.rows[0] ?? null;
}

export async function deleteProduct(id: string): Promise<boolean> {
  const result = await pool.query('DELETE FROM products WHERE id = $1', [id]);
  return (result.rowCount ?? 0) > 0;
}

export async function incrementViews(id: string): Promise<void> {
  await pool.query('UPDATE products SET views = views + 1 WHERE id = $1', [id]);
}
