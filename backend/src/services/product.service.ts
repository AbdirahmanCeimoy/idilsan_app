/**
 * Product service — business logic for products.
 *
 * Rules:
 *   - Only vendors with a shop can create products
 *   - A vendor can only touch products in their OWN shop
 *   - Public can only see active products in approved shops
 *   - Category must exist
 *   - Slug is auto-generated per shop (unique per shop, not globally)
 */
import { ApiError } from '../utils/apiError';
import * as prodDb from '../db/queries/product.queries';
import * as shopDb from '../db/queries/shop.queries';
import * as catDb from '../db/queries/category.queries';
import { ProductCondition, Product } from '../types/database';

function slugify(name: string): string {
  return name
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9\s-]/g, '')
    .replace(/\s+/g, '-')
    .replace(/-+/g, '-')
    .substring(0, 180);
}

async function requireOwnedShop(userId: string) {
  const shop = await shopDb.findShopByOwnerId(userId);
  if (!shop) throw ApiError.forbidden('You must own a shop first');
  if (shop.status !== 'approved') {
    throw ApiError.forbidden(
      `Your shop is "${shop.status}". Only approved shops can manage products.`
    );
  }
  return shop;
}

async function requireCategory(categoryId: string) {
  const cat = await catDb.findCategoryById(categoryId);
  if (!cat) throw ApiError.badRequest('Category does not exist');
  if (!cat.is_active) throw ApiError.badRequest('Category is inactive');
  return cat;
}

export interface CreateProductInput {
  categoryId: string;
  name: string;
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
  userId: string,
  input: CreateProductInput
): Promise<Product> {
  const shop = await requireOwnedShop(userId);
  await requireCategory(input.categoryId);

  const slug = `${slugify(input.name)}-${Date.now().toString(36)}`;

  return prodDb.createProduct({
    shopId: shop.id,
    categoryId: input.categoryId,
    name: input.name,
    slug,
    description: input.description,
    images: input.images,
    price: input.price,
    originalPrice: input.originalPrice,
    unit: input.unit,
    stock: input.stock,
    minOrder: input.minOrder,
    condition: input.condition,
    specifications: input.specifications,
    tags: input.tags,
  });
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
}

export async function listPublic(opts: ListProductsOptions) {
  return prodDb.listProducts({ ...opts, publicOnly: true });
}

export async function listMine(userId: string, page: number, limit: number) {
  const shop = await requireOwnedShop(userId);
  return prodDb.listProducts({
    shopId: shop.id,
    page,
    limit,
    publicOnly: false,
  });
}

export async function getPublicById(id: string): Promise<Product> {
  const prod = await prodDb.findProductWithOwner(id);
  if (!prod) throw ApiError.notFound('Product not found');
  if (!prod.is_active || prod.shop_status !== 'approved') {
    throw ApiError.notFound('Product not found');
  }
  // Fire-and-forget view counter
  prodDb.incrementViews(id).catch(() => {
    /* non-critical */
  });
  // Strip join fields
  const { owner_id: _o, shop_status: _s, ...pub } = prod;
  return pub as Product;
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
  userId: string,
  id: string,
  input: UpdateProductInput
): Promise<Product> {
  const prod = await prodDb.findProductWithOwner(id);
  if (!prod) throw ApiError.notFound('Product not found');
  if (prod.owner_id !== userId) {
    throw ApiError.forbidden('You do not own this product');
  }
  if (input.categoryId) await requireCategory(input.categoryId);

  const updated = await prodDb.updateProduct(id, input);
  if (!updated) throw ApiError.internal('Update failed');
  return updated;
}

export async function deleteProduct(
  userId: string,
  id: string
): Promise<void> {
  const prod = await prodDb.findProductWithOwner(id);
  if (!prod) throw ApiError.notFound('Product not found');
  if (prod.owner_id !== userId) {
    throw ApiError.forbidden('You do not own this product');
  }
  const ok = await prodDb.deleteProduct(id);
  if (!ok) throw ApiError.internal('Delete failed');
}
