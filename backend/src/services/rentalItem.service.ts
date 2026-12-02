/**
 * Rental Item service — business logic for rental equipment.
 *
 * Rules:
 *   - Vendor must own an approved shop
 *   - Category must be of type='rental' (not 'material')
 *   - If weekly_rate is set, it must be <= 7 * daily_rate (natural sanity)
 *   - If monthly_rate is set, it must be <= 30 * daily_rate
 *   - requires_operator=true → operator_fee_per_day required
 *   - delivery_available=true → delivery_fee required
 */
import { ApiError } from '../utils/apiError';
import * as rentalDb from '../db/queries/rentalItem.queries';
import * as shopDb from '../db/queries/shop.queries';
import * as catDb from '../db/queries/category.queries';
import { RentalCondition, RentalItem } from '../types/database';

function slugify(name: string): string {
  return name
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9\s-]/g, '')
    .replace(/\s+/g, '-')
    .replace(/-+/g, '-')
    .substring(0, 180);
}

async function requireOwnedApprovedShop(userId: string) {
  const shop = await shopDb.findShopByOwnerId(userId);
  if (!shop) throw ApiError.forbidden('You must own a shop first');
  if (shop.status !== 'approved') {
    throw ApiError.forbidden(
      `Your shop is "${shop.status}". Only approved shops can manage rental items.`
    );
  }
  return shop;
}

async function requireRentalCategory(categoryId: string) {
  const cat = await catDb.findCategoryById(categoryId);
  if (!cat) throw ApiError.badRequest('Category does not exist');
  if (!cat.is_active) throw ApiError.badRequest('Category is inactive');
  if (cat.type !== 'rental') {
    throw ApiError.badRequest(
      `Category "${cat.name}" is type "${cat.type}". Rental items need a rental category.`
    );
  }
  return cat;
}

function validatePricing(input: {
  dailyRate: number;
  weeklyRate?: number | null;
  monthlyRate?: number | null;
  requiresOperator?: boolean;
  operatorFeePerDay?: number | null;
  deliveryAvailable?: boolean;
  deliveryFee?: number | null;
}) {
  if (input.weeklyRate != null && input.weeklyRate > input.dailyRate * 7) {
    throw ApiError.badRequest(
      'Weekly rate should not exceed 7 × daily rate'
    );
  }
  if (input.monthlyRate != null && input.monthlyRate > input.dailyRate * 30) {
    throw ApiError.badRequest(
      'Monthly rate should not exceed 30 × daily rate'
    );
  }
  if (input.requiresOperator && !input.operatorFeePerDay) {
    throw ApiError.badRequest(
      'operatorFeePerDay is required when requiresOperator is true'
    );
  }
  if (input.deliveryAvailable && !input.deliveryFee) {
    throw ApiError.badRequest(
      'deliveryFee is required when deliveryAvailable is true'
    );
  }
}

export interface CreateRentalItemInput {
  categoryId: string;
  name: string;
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
  userId: string,
  input: CreateRentalItemInput
): Promise<RentalItem> {
  const shop = await requireOwnedApprovedShop(userId);
  await requireRentalCategory(input.categoryId);
  validatePricing(input);

  const slug = `${slugify(input.name)}-${Date.now().toString(36)}`;

  return rentalDb.createRentalItem({
    shopId: shop.id,
    slug,
    ...input,
  });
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
}

export async function listPublic(opts: ListRentalItemsOptions) {
  return rentalDb.listRentalItems({ ...opts, publicOnly: true });
}

export async function listMine(userId: string, page: number, limit: number) {
  const shop = await requireOwnedApprovedShop(userId);
  return rentalDb.listRentalItems({
    shopId: shop.id,
    page,
    limit,
    publicOnly: false,
  });
}

export async function getPublicById(id: string): Promise<RentalItem> {
  const r = await rentalDb.findRentalItemWithOwner(id);
  if (!r) throw ApiError.notFound('Rental item not found');
  if (!r.is_active || r.shop_status !== 'approved') {
    throw ApiError.notFound('Rental item not found');
  }
  const { owner_id: _o, shop_status: _s, ...pub } = r;
  return pub as RentalItem;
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
  userId: string,
  id: string,
  input: UpdateRentalItemInput
): Promise<RentalItem> {
  const existing = await rentalDb.findRentalItemWithOwner(id);
  if (!existing) throw ApiError.notFound('Rental item not found');
  if (existing.owner_id !== userId) {
    throw ApiError.forbidden('You do not own this rental item');
  }
  if (input.categoryId) await requireRentalCategory(input.categoryId);

  // Validate pricing coherence against the merged future state
  validatePricing({
    dailyRate: input.dailyRate ?? Number(existing.daily_rate),
    weeklyRate: input.weeklyRate ?? existing.weekly_rate,
    monthlyRate: input.monthlyRate ?? existing.monthly_rate,
    requiresOperator:
      input.requiresOperator ?? existing.requires_operator,
    operatorFeePerDay:
      input.operatorFeePerDay ?? existing.operator_fee_per_day,
    deliveryAvailable:
      input.deliveryAvailable ?? existing.delivery_available,
    deliveryFee: input.deliveryFee ?? existing.delivery_fee,
  });

  const updated = await rentalDb.updateRentalItem(id, input);
  if (!updated) throw ApiError.internal('Update failed');
  return updated;
}

export async function deleteRentalItem(userId: string, id: string) {
  const existing = await rentalDb.findRentalItemWithOwner(id);
  if (!existing) throw ApiError.notFound('Rental item not found');
  if (existing.owner_id !== userId) {
    throw ApiError.forbidden('You do not own this rental item');
  }
  const ok = await rentalDb.deleteRentalItem(id);
  if (!ok) throw ApiError.internal('Delete failed');
}
