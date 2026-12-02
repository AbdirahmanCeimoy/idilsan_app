/**
 * Rental service — booking engine + full lifecycle workflow.
 *
 * Lifecycle:
 *   pending → confirmed → active → returned → completed
 *                               ↓
 *                            overdue  (if end_date passed before return)
 *                   ↓
 *               cancelled  (only before active)
 *
 * Checkout:
 *   1. Validate delivery address
 *   2. Read rental cart items
 *   3. For each item, validate quantity/dates against the live rental_item
 *   4. Compute:  rental_fee  = price_per_day * days * quantity
 *                operator_fee = operator_fee_per_day * days * quantity (if required)
 *                delivery_fee = rental_item.delivery_fee (if delivery_available)
 *                commission   = (rental_fee + operator_fee) * shop.rental_commission_rate / 100
 *                total        = rental_fee + operator_fee + delivery_fee + deposit
 *   5. Transactional insert + cart cleanup
 *
 * Status transitions (who can):
 *   pending   → confirmed/cancelled  — vendor or admin
 *   confirmed → active/cancelled     — vendor (markPickup)
 *   active    → returned             — vendor (markReturn, auto-computes late fee)
 *   returned  → completed            — vendor/admin (finalize refund)
 *
 * On markReturn, we compute:
 *   late_hours = max(0, (actual_return - end_date) / 1 hour) - grace_period
 *   late_fee   = late_hours * rental_item.late_fee_per_hour * quantity
 *   refund_amount = deposit - damage_fee - late_fee  (clamped at 0)
 */
import { ApiError } from '../utils/apiError';
import * as rentalDb from '../db/queries/rental.queries';
import * as cartDb from '../db/queries/cart.queries';
import * as addressDb from '../db/queries/address.queries';
import * as shopDb from '../db/queries/shop.queries';
import * as rentalItemDb from '../db/queries/rentalItem.queries';
import {
  Rental,
  RentalStatus,
  RentalPaymentStatus,
  PaymentMethod,
  UserRole,
} from '../types/database';

function daysBetween(start: Date, end: Date): number {
  return Math.ceil((end.getTime() - start.getTime()) / (1000 * 60 * 60 * 24));
}

export interface CheckoutRentalsInput {
  deliveryAddressId: string;
  paymentMethod: PaymentMethod;
  notes?: string;
}

export async function checkout(
  customerId: string,
  input: CheckoutRentalsInput
): Promise<Rental[]> {
  const address = await addressDb.findAddressById(input.deliveryAddressId);
  if (!address) throw ApiError.badRequest('Delivery address not found');
  if (address.user_id !== customerId) throw ApiError.forbidden();

  const rows = await cartDb.listCart(customerId);
  const rentalRows = rows.filter((r) => r.rental_item_id);
  if (rentalRows.length === 0) {
    throw ApiError.badRequest('Cart has no rental items to check out');
  }

  const drafts: rentalDb.RentalDraft[] = [];
  const cartItemIdsToDelete: string[] = [];

  for (const r of rentalRows) {
    const item = await rentalItemDb.findRentalItemWithOwner(r.rental_item_id!);
    if (!item || !item.is_active || item.shop_status !== 'approved') {
      throw ApiError.badRequest(
        `Rental item "${r.rental_name}" is no longer available`
      );
    }
    if (r.quantity > item.quantity) {
      throw ApiError.badRequest(
        `Only ${item.quantity} of "${item.name}" available`
      );
    }

    const shop = await shopDb.findShopById(r.shop_id);
    if (!shop) throw ApiError.internal('Shop missing');

    const pricePerDay = Number(item.daily_rate);
    const days = daysBetween(r.rental_start_date!, r.rental_end_date!);
    const rentalFee = pricePerDay * days * r.quantity;
    const deposit = Number(item.deposit) * r.quantity;
    const operatorFee =
      item.requires_operator && item.operator_fee_per_day
        ? Number(item.operator_fee_per_day) * days * r.quantity
        : 0;
    const deliveryFee =
      item.delivery_available && item.delivery_fee
        ? Number(item.delivery_fee)
        : 0;
    const commRate = Number(shop.rental_commission_rate);
    const commission = Number(
      (((rentalFee + operatorFee) * commRate) / 100).toFixed(2)
    );
    const total = rentalFee + operatorFee + deliveryFee + deposit;

    drafts.push({
      customerId,
      shopId: r.shop_id,
      itemId: item.id,
      itemName: item.name,
      quantity: r.quantity,
      startDate: r.rental_start_date!,
      endDate: r.rental_end_date!,
      durationDays: days,
      pricePerDay,
      rentalFee,
      deposit,
      operatorFee,
      deliveryFee,
      commission,
      total,
      paymentMethod: input.paymentMethod,
      notes: input.notes ?? null,
    });
    cartItemIdsToDelete.push(r.cart_item_id);
  }

  return rentalDb.runRentalCheckout({ drafts, cartItemIdsToDelete });
}

// ============================================================
// ACCESS CONTROL
// ============================================================

async function requireViewAccess(
  userId: string,
  userRole: UserRole,
  rentalId: string
): Promise<Rental> {
  const rental = await rentalDb.findRentalById(rentalId);
  if (!rental) throw ApiError.notFound('Rental not found');
  if (userRole === 'admin') return rental;
  if (rental.customer_id === userId) return rental;
  if (userRole === 'vendor') {
    const shop = await shopDb.findShopByOwnerId(userId);
    if (shop && shop.id === rental.shop_id) return rental;
  }
  throw ApiError.notFound('Rental not found');
}

async function requireManagerAccess(
  userId: string,
  userRole: UserRole,
  rentalId: string
): Promise<Rental> {
  const rental = await rentalDb.findRentalById(rentalId);
  if (!rental) throw ApiError.notFound('Rental not found');
  if (userRole === 'admin') return rental;
  if (userRole === 'vendor') {
    const shop = await shopDb.findShopByOwnerId(userId);
    if (shop && shop.id === rental.shop_id) return rental;
  }
  throw ApiError.forbidden('Only vendor or admin can manage this rental');
}

export async function getOne(
  userId: string,
  userRole: UserRole,
  rentalId: string
) {
  return requireViewAccess(userId, userRole, rentalId);
}

export interface ListRentalsQuery {
  status?: RentalStatus;
  paymentStatus?: RentalPaymentStatus;
  page: number;
  limit: number;
  shopId?: string;
  customerId?: string;
}

export async function listForUser(
  userId: string,
  userRole: UserRole,
  q: ListRentalsQuery
) {
  if (userRole === 'customer') {
    return rentalDb.listRentals({
      customerId: userId,
      status: q.status,
      paymentStatus: q.paymentStatus,
      page: q.page,
      limit: q.limit,
    });
  }
  if (userRole === 'vendor') {
    const shop = await shopDb.findShopByOwnerId(userId);
    if (!shop) return { rows: [], total: 0 };
    return rentalDb.listRentals({
      shopId: shop.id,
      status: q.status,
      paymentStatus: q.paymentStatus,
      page: q.page,
      limit: q.limit,
    });
  }
  return rentalDb.listRentals({
    shopId: q.shopId,
    customerId: q.customerId,
    status: q.status,
    paymentStatus: q.paymentStatus,
    page: q.page,
    limit: q.limit,
  });
}

// ============================================================
// STATUS TRANSITIONS
// ============================================================

const FORWARD: Record<RentalStatus, RentalStatus[]> = {
  pending: ['confirmed', 'cancelled'],
  confirmed: ['active', 'cancelled'],
  active: ['returned', 'overdue'],
  returned: ['completed'],
  completed: [],
  cancelled: [],
  overdue: ['returned'],
};

function canTransition(from: RentalStatus, to: RentalStatus): boolean {
  return FORWARD[from].includes(to);
}

/**
 * Vendor confirms a pending booking.
 */
export async function confirm(
  userId: string,
  userRole: UserRole,
  id: string
): Promise<Rental> {
  const rental = await requireManagerAccess(userId, userRole, id);
  if (!canTransition(rental.status, 'confirmed')) {
    throw ApiError.badRequest(
      `Cannot confirm a rental in status "${rental.status}"`
    );
  }
  const r = await rentalDb.updateRentalStatus(id, 'confirmed');
  if (!r) throw ApiError.internal();
  return r;
}

/**
 * Vendor records pickup (customer took the item).
 * condition_pickup is a free-form JSON (photos array, notes, etc.).
 */
export async function markPickup(
  userId: string,
  userRole: UserRole,
  id: string,
  conditionPickup: Record<string, unknown>
): Promise<Rental> {
  const rental = await requireManagerAccess(userId, userRole, id);
  if (!canTransition(rental.status, 'active')) {
    throw ApiError.badRequest(
      `Cannot pick up a rental in status "${rental.status}"`
    );
  }
  const r = await rentalDb.updateRentalStatus(id, 'active', {
    conditionPickup,
  });
  if (!r) throw ApiError.internal();
  return r;
}

/**
 * Vendor records return. Backend computes:
 *   late_hours = max(0, (actualReturn - end_date) in hours - grace_period)
 *   late_fee   = late_hours * rental_item.late_fee_per_hour * quantity
 *   refund_amount = deposit - damage_fee - late_fee (floored at 0)
 */
export async function markReturn(
  userId: string,
  userRole: UserRole,
  id: string,
  input: {
    actualReturnDate: Date;
    conditionReturn: Record<string, unknown>;
    damageFee?: number;
  }
): Promise<Rental> {
  const rental = await requireManagerAccess(userId, userRole, id);
  if (rental.status !== 'active' && rental.status !== 'overdue') {
    throw ApiError.badRequest(
      `Cannot return a rental in status "${rental.status}"`
    );
  }

  const item = await rentalItemDb.findRentalItemById(rental.item_id);
  if (!item) throw ApiError.internal('Rental item missing');

  const graceMs = item.grace_period_minutes * 60 * 1000;
  const lateMs = input.actualReturnDate.getTime() - rental.end_date.getTime();
  const effectiveLateMs = Math.max(0, lateMs - graceMs);
  const lateHours = Number((effectiveLateMs / (1000 * 60 * 60)).toFixed(2));
  const lateFee = Number(
    (lateHours * Number(item.late_fee_per_hour) * rental.quantity).toFixed(2)
  );

  const damageFee = input.damageFee ?? 0;
  const refund = Math.max(
    0,
    Number(rental.deposit) - damageFee - lateFee
  );

  const r = await rentalDb.updateRentalStatus(id, 'returned', {
    actualReturnDate: input.actualReturnDate,
    conditionReturn: input.conditionReturn,
    lateHours,
    lateFee,
    damageFee,
    refundAmount: Number(refund.toFixed(2)),
  });
  if (!r) throw ApiError.internal();
  return r;
}

/**
 * Final step — vendor/admin marks the booking completed after handling refund.
 */
export async function complete(
  userId: string,
  userRole: UserRole,
  id: string
): Promise<Rental> {
  const rental = await requireManagerAccess(userId, userRole, id);
  if (!canTransition(rental.status, 'completed')) {
    throw ApiError.badRequest(
      `Cannot complete a rental in status "${rental.status}"`
    );
  }
  const r = await rentalDb.updateRentalStatus(id, 'completed');
  if (!r) throw ApiError.internal();
  return r;
}

export async function cancel(
  userId: string,
  userRole: UserRole,
  id: string,
  reason: string
): Promise<Rental> {
  const rental = await rentalDb.findRentalById(id);
  if (!rental) throw ApiError.notFound('Rental not found');

  const isCustomer = rental.customer_id === userId;
  const isAdmin = userRole === 'admin';
  let isVendor = false;
  if (userRole === 'vendor') {
    const shop = await shopDb.findShopByOwnerId(userId);
    isVendor = !!shop && shop.id === rental.shop_id;
  }
  if (!isCustomer && !isVendor && !isAdmin) {
    throw ApiError.notFound('Rental not found');
  }

  if (isCustomer && !isAdmin && !isVendor) {
    if (!['pending', 'confirmed'].includes(rental.status)) {
      throw ApiError.badRequest(
        'You can only cancel pending or confirmed rentals'
      );
    }
  }
  if (!canTransition(rental.status, 'cancelled')) {
    throw ApiError.badRequest(
      `Cannot cancel a rental in status "${rental.status}"`
    );
  }
  const r = await rentalDb.updateRentalStatus(id, 'cancelled', {
    cancellationReason: reason,
  });
  if (!r) throw ApiError.internal();
  return r;
}

export async function setPaymentStatus(
  userId: string,
  userRole: UserRole,
  id: string,
  paymentStatus: RentalPaymentStatus
): Promise<Rental> {
  if (userRole !== 'admin') {
    throw ApiError.forbidden('Only admin can mark payment status');
  }
  const rental = await rentalDb.findRentalById(id);
  if (!rental) throw ApiError.notFound('Rental not found');
  const r = await rentalDb.updateRentalPaymentStatus(id, paymentStatus);
  if (!r) throw ApiError.internal();
  return r;
}
