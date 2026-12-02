/**
 * Cart service — the trickiest service so far because cart items are
 * polymorphic (product OR rental) and each path has different rules.
 *
 * Rules:
 *   PRODUCTS
 *     - Product must exist, be active, in an approved shop
 *     - Quantity must be <= stock and >= min_order
 *     - If user already has this product in cart, UPDATE the quantity
 *       instead of creating a duplicate row
 *
 *   RENTALS
 *     - Rental item must exist, be active, in an approved shop
 *     - start_date must be in the future (or today)
 *     - end_date must be after start_date
 *     - Max rental duration: 365 days (sanity cap)
 *     - Quantity must be <= available quantity
 *
 *   OWNERSHIP
 *     - Each cart item row is owned by the user — can only touch own rows
 *
 *   PRICING (returned by getCart)
 *     - Product subtotal = price * quantity
 *     - Rental subtotal  = daily_rate * days * quantity
 *     - Days = ceil((end - start) / 1 day)
 *     - Rental also carries a refundable deposit per unit (shown separately)
 */
import { ApiError } from '../utils/apiError';
import * as cartDb from '../db/queries/cart.queries';
import * as prodDb from '../db/queries/product.queries';
import * as rentalDb from '../db/queries/rentalItem.queries';

const MAX_RENTAL_DAYS = 365;

function daysBetween(start: Date, end: Date): number {
  const ms = end.getTime() - start.getTime();
  return Math.ceil(ms / (1000 * 60 * 60 * 24));
}

export async function addProduct(
  userId: string,
  productId: string,
  quantity: number
) {
  const prod = await prodDb.findProductWithOwner(productId);
  if (!prod) throw ApiError.notFound('Product not found');
  if (!prod.is_active || prod.shop_status !== 'approved') {
    throw ApiError.badRequest('Product is not available');
  }

  const existing = await cartDb.findExistingProductInCart(userId, productId);

  if (existing) {
    // Merging with an existing cart row — min_order was enforced on first add;
    // any positive increment is fine as long as stock holds.
    const newQty = existing.quantity + quantity;
    if (newQty > prod.stock) {
      throw ApiError.badRequest(
        `You already have ${existing.quantity} in cart; stock is ${prod.stock}`
      );
    }
    const updated = await cartDb.updateQuantity(existing.id, newQty);
    if (!updated) throw ApiError.internal('Failed to update cart');
    return updated;
  }

  // First add — enforce min_order
  if (quantity < prod.min_order) {
    throw ApiError.badRequest(
      `Minimum order is ${prod.min_order} ${prod.unit}`
    );
  }
  if (quantity > prod.stock) {
    throw ApiError.badRequest(`Only ${prod.stock} ${prod.unit} in stock`);
  }

  return cartDb.addProductToCart({ userId, productId, quantity });
}

export async function addRental(
  userId: string,
  rentalItemId: string,
  quantity: number,
  startDate: Date,
  endDate: Date
) {
  const item = await rentalDb.findRentalItemWithOwner(rentalItemId);
  if (!item) throw ApiError.notFound('Rental item not found');
  if (!item.is_active || item.shop_status !== 'approved') {
    throw ApiError.badRequest('Rental item is not available');
  }
  if (quantity < 1 || quantity > item.quantity) {
    throw ApiError.badRequest(
      `Quantity must be between 1 and ${item.quantity}`
    );
  }

  const now = new Date();
  // Allow bookings from today onward (strip time comparison, be forgiving)
  const todayStart = new Date(
    now.getFullYear(),
    now.getMonth(),
    now.getDate()
  );
  if (startDate < todayStart) {
    throw ApiError.badRequest('Start date cannot be in the past');
  }
  if (endDate <= startDate) {
    throw ApiError.badRequest('End date must be after start date');
  }
  const days = daysBetween(startDate, endDate);
  if (days > MAX_RENTAL_DAYS) {
    throw ApiError.badRequest(
      `Rental period cannot exceed ${MAX_RENTAL_DAYS} days`
    );
  }

  return cartDb.addRentalToCart({
    userId,
    rentalItemId,
    quantity,
    startDate,
    endDate,
  });
}

export interface CartItemView {
  cartItemId: string;
  type: 'product' | 'rental';
  name: string;
  image: string | null;
  quantity: number;
  // Product
  price?: number;
  unit?: string;
  subtotal: number;
  // Rental
  dailyRate?: number;
  deposit?: number;
  days?: number;
  startDate?: Date;
  endDate?: Date;
  depositTotal?: number;
}

export interface CartGroupView {
  shopId: string;
  shopName: string;
  items: CartItemView[];
  shopSubtotal: number;
  shopDeposit: number;
}

export interface CartView {
  shops: CartGroupView[];
  itemCount: number;
  grandSubtotal: number;
  grandDeposit: number;
  grandTotal: number; // subtotal + deposit (for display; actual payment flow computes properly later)
}

export async function getCart(userId: string): Promise<CartView> {
  const rows = await cartDb.listCart(userId);

  const byShop = new Map<string, CartGroupView>();

  for (const r of rows) {
    const shopId = r.shop_id;
    if (!byShop.has(shopId)) {
      byShop.set(shopId, {
        shopId,
        shopName: r.shop_name,
        items: [],
        shopSubtotal: 0,
        shopDeposit: 0,
      });
    }
    const group = byShop.get(shopId)!;

    if (r.product_id) {
      const price = Number(r.product_price);
      const subtotal = price * r.quantity;
      group.items.push({
        cartItemId: r.cart_item_id,
        type: 'product',
        name: r.product_name!,
        image: r.product_images?.[0] ?? null,
        quantity: r.quantity,
        price,
        unit: r.product_unit!,
        subtotal,
      });
      group.shopSubtotal += subtotal;
    } else if (r.rental_item_id) {
      const dailyRate = Number(r.rental_daily_rate);
      const deposit = Number(r.rental_deposit);
      const days = daysBetween(r.rental_start_date!, r.rental_end_date!);
      const subtotal = dailyRate * days * r.quantity;
      const depositTotal = deposit * r.quantity;
      group.items.push({
        cartItemId: r.cart_item_id,
        type: 'rental',
        name: r.rental_name!,
        image: r.rental_images?.[0] ?? null,
        quantity: r.quantity,
        dailyRate,
        deposit,
        days,
        startDate: r.rental_start_date!,
        endDate: r.rental_end_date!,
        subtotal,
        depositTotal,
      });
      group.shopSubtotal += subtotal;
      group.shopDeposit += depositTotal;
    }
  }

  const shops = Array.from(byShop.values());
  let itemCount = 0;
  let grandSubtotal = 0;
  let grandDeposit = 0;
  for (const g of shops) {
    itemCount += g.items.length;
    grandSubtotal += g.shopSubtotal;
    grandDeposit += g.shopDeposit;
  }

  return {
    shops,
    itemCount,
    grandSubtotal,
    grandDeposit,
    grandTotal: grandSubtotal + grandDeposit,
  };
}

async function requireOwnership(userId: string, cartItemId: string) {
  const row = await cartDb.findCartItemById(cartItemId);
  if (!row) throw ApiError.notFound('Cart item not found');
  if (row.user_id !== userId) throw ApiError.forbidden();
  return row;
}

export async function updateItem(
  userId: string,
  cartItemId: string,
  input: {
    quantity?: number;
    rentalStartDate?: Date;
    rentalEndDate?: Date;
  }
) {
  const row = await requireOwnership(userId, cartItemId);

  // Product path
  if (row.product_id) {
    if (!input.quantity) {
      throw ApiError.badRequest('quantity is required for product items');
    }
    const prod = await prodDb.findProductById(row.product_id);
    if (!prod) throw ApiError.notFound('Product no longer exists');
    if (input.quantity < prod.min_order) {
      throw ApiError.badRequest(`Minimum order is ${prod.min_order}`);
    }
    if (input.quantity > prod.stock) {
      throw ApiError.badRequest(`Only ${prod.stock} in stock`);
    }
    const updated = await cartDb.updateQuantity(cartItemId, input.quantity);
    if (!updated) throw ApiError.internal('Update failed');
    return updated;
  }

  // Rental path
  if (row.rental_item_id) {
    const startDate = input.rentalStartDate ?? row.rental_start_date!;
    const endDate = input.rentalEndDate ?? row.rental_end_date!;
    if (endDate <= startDate) {
      throw ApiError.badRequest('End date must be after start date');
    }
    if (daysBetween(startDate, endDate) > MAX_RENTAL_DAYS) {
      throw ApiError.badRequest(
        `Rental period cannot exceed ${MAX_RENTAL_DAYS} days`
      );
    }
    const updated = await cartDb.updateRentalDates(
      cartItemId,
      startDate,
      endDate
    );
    if (!updated) throw ApiError.internal('Update failed');

    if (input.quantity !== undefined) {
      const item = await rentalDb.findRentalItemById(row.rental_item_id);
      if (!item) throw ApiError.notFound('Rental item no longer exists');
      if (input.quantity < 1 || input.quantity > item.quantity) {
        throw ApiError.badRequest(
          `Quantity must be between 1 and ${item.quantity}`
        );
      }
      return cartDb.updateQuantity(cartItemId, input.quantity);
    }
    return updated;
  }

  throw ApiError.internal('Cart row has neither product nor rental');
}

export async function removeItem(userId: string, cartItemId: string) {
  await requireOwnership(userId, cartItemId);
  await cartDb.deleteCartItem(cartItemId);
}

export async function clear(userId: string): Promise<number> {
  return cartDb.clearCart(userId);
}
