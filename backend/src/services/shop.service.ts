/**
 * Shop service — Business rules for the shops resource.
 *
 * What lives here:
 *   - "A user can only have ONE shop"
 *   - "A slug must be unique — if taken, append a suffix"
 *   - "On creation, status is pending"
 *   - "Creating a shop makes the user a vendor"
 *
 * What does NOT live here:
 *   - SQL (that's in shop.queries.ts)
 *   - HTTP (req/res is in shop.controller.ts)
 */
import { ApiError } from '../utils/apiError';
import * as shopDb from '../db/queries/shop.queries';
import { Shop, ShopStatus } from '../types/database';

/**
 * Turn a shop name into a URL-safe slug.
 *   "ENG Construction Store!" → "eng-construction-store"
 */
function slugify(name: string): string {
  return name
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9\s-]/g, '')
    .replace(/\s+/g, '-')
    .replace(/-+/g, '-')
    .substring(0, 180);
}

/**
 * If "eng-store" is taken, try "eng-store-1", "eng-store-2", ...
 * Up to 100 attempts before giving up.
 */
async function generateUniqueSlug(baseName: string): Promise<string> {
  const base = slugify(baseName);
  if (!base) throw ApiError.badRequest('Name produces an empty slug');

  for (let i = 0; i < 100; i++) {
    const candidate = i === 0 ? base : `${base}-${i}`;
    const existing = await shopDb.findShopBySlug(candidate);
    if (!existing) return candidate;
  }
  throw ApiError.internal('Could not generate a unique slug');
}

export interface RegisterShopInput {
  name: string;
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

export async function registerShop(
  ownerId: string,
  input: RegisterShopInput
): Promise<Shop> {
  // Rule 1: one shop per owner
  const existing = await shopDb.findShopByOwnerId(ownerId);
  if (existing) {
    throw ApiError.conflict('You already have a shop registered');
  }

  // Rule 2: unique slug
  const slug = await generateUniqueSlug(input.name);

  // Rule 3: create with default status = pending (set by DB)
  const shop = await shopDb.createShop({ ownerId, slug, ...input });

  // Rule 4: promote owner to vendor
  await shopDb.updateUserRole(ownerId, 'vendor');

  return shop;
}

export async function getPublicShops(
  page: number,
  limit: number,
  city?: string
) {
  // Only approved shops are public
  return shopDb.listShops({ status: 'approved', city, page, limit });
}

export async function getShopById(id: string): Promise<Shop> {
  const shop = await shopDb.findShopById(id);
  if (!shop) throw ApiError.notFound('Shop not found');
  return shop;
}

export async function getMyShop(ownerId: string): Promise<Shop> {
  const shop = await shopDb.findShopByOwnerId(ownerId);
  if (!shop) throw ApiError.notFound('You have no shop yet');
  return shop;
}

export async function approveShop(id: string): Promise<Shop> {
  const shop = await shopDb.findShopById(id);
  if (!shop) throw ApiError.notFound('Shop not found');
  if (shop.status === 'approved') {
    throw ApiError.badRequest('Shop is already approved');
  }
  const updated = await shopDb.updateShopStatus(id, 'approved');
  if (!updated) throw ApiError.internal('Failed to approve shop');
  return updated;
}

export async function rejectShop(id: string, reason: string): Promise<Shop> {
  const shop = await shopDb.findShopById(id);
  if (!shop) throw ApiError.notFound('Shop not found');
  const updated = await shopDb.updateShopStatus(id, 'rejected', reason);
  if (!updated) throw ApiError.internal('Failed to reject shop');
  return updated;
}

// Listing all shops (admin only) — includes pending/rejected/suspended
export async function getAllShops(
  page: number,
  limit: number,
  status?: ShopStatus
) {
  return shopDb.listShops({ status, page, limit });
}
