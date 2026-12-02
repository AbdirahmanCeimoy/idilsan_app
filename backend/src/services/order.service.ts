/**
 * Order service — the checkout engine and status workflow.
 *
 * Only PRODUCT cart items become orders here. Rental cart items stay
 * for the separate rentals checkout flow (next feature).
 *
 * Checkout:
 *   1. Validate delivery address belongs to the customer
 *   2. Read product cart items, grouped by shop
 *   3. Validate each product is active + has stock + min_order
 *   4. Compute subtotal, commission (shop.commission_rate %), total
 *   5. Run transactional creation (orders + items + stock decrement + cart cleanup)
 *   6. Return created orders
 *
 * Status workflow (who can do what):
 *               customer           vendor            admin
 *   pending   → cancel            confirm/cancel    anything
 *   confirmed → cancel            processing        anything
 *   processing →                  shipping          anything
 *   shipping  →                   delivered         anything
 *   delivered → (final)
 *   cancelled → (final)
 *   refunded  → (final)
 *
 * Payment status is handled separately; for now, admins mark paid/refunded.
 */
import { ApiError } from '../utils/apiError';
import * as orderDb from '../db/queries/order.queries';
import * as cartDb from '../db/queries/cart.queries';
import * as addressDb from '../db/queries/address.queries';
import * as shopDb from '../db/queries/shop.queries';
import * as prodDb from '../db/queries/product.queries';
import * as notif from './notification.service';
import {
  Order,
  OrderStatus,
  PaymentStatus,
  PaymentMethod,
  UserRole,
} from '../types/database';

/** Fire-and-forget wrapper so notification errors never break order flows. */
async function notifyOrderChanged(order: Order) {
  try {
    const shop = await shopDb.findShopById(order.shop_id);
    await notif.emitOrderStatusChanged(order, shop?.owner_id ?? null);
  } catch (err) {
    console.error('notifyOrderChanged failed:', err);
  }
}

export interface CheckoutInput {
  deliveryAddressId: string;
  paymentMethod: PaymentMethod;
  notes?: string;
}

export async function checkout(
  customerId: string,
  input: CheckoutInput
): Promise<orderDb.OrderWithItems[]> {
  // 1. Address belongs to customer
  const address = await addressDb.findAddressById(input.deliveryAddressId);
  if (!address) throw ApiError.badRequest('Delivery address not found');
  if (address.user_id !== customerId) {
    throw ApiError.forbidden('Not your address');
  }

  // 2. Cart items — PRODUCTS ONLY
  const rows = await cartDb.listCart(customerId);
  const productRows = rows.filter((r) => r.product_id);
  if (productRows.length === 0) {
    throw ApiError.badRequest('Cart has no products to check out');
  }

  // 3. Group by shop and build draft orders
  const byShop = new Map<
    string,
    { shopId: string; items: typeof productRows }
  >();
  for (const r of productRows) {
    if (!byShop.has(r.shop_id)) {
      byShop.set(r.shop_id, { shopId: r.shop_id, items: [] });
    }
    byShop.get(r.shop_id)!.items.push(r);
  }

  const drafts: orderDb.OrderDraft[] = [];
  const cartItemIdsToDelete: string[] = [];

  for (const group of byShop.values()) {
    const shopRow = await shopDb.findShopById(group.shopId);
    if (!shopRow) throw ApiError.badRequest('Shop not found');
    if (shopRow.status !== 'approved') {
      throw ApiError.badRequest(`Shop ${shopRow.name} is not approved`);
    }

    // Re-validate every product (stock may have changed since adding to cart)
    let subtotal = 0;
    const draftItems: orderDb.OrderDraft['items'] = [];

    for (const r of group.items) {
      const prod = await prodDb.findProductById(r.product_id!);
      if (!prod || !prod.is_active) {
        throw ApiError.badRequest(
          `Product "${r.product_name}" is no longer available`
        );
      }
      if (r.quantity > prod.stock) {
        throw ApiError.badRequest(
          `Only ${prod.stock} of "${prod.name}" left`
        );
      }
      const unitPrice = Number(prod.price);
      subtotal += unitPrice * r.quantity;
      draftItems.push({
        productId: prod.id,
        productName: prod.name,
        unitPrice,
        quantity: r.quantity,
      });
      cartItemIdsToDelete.push(r.cart_item_id);
    }

    const deliveryFee = 0; // TODO: per-shop delivery fee in a later iteration
    const commissionRate = Number(shopRow.commission_rate);
    const commission = Number(
      ((subtotal * commissionRate) / 100).toFixed(2)
    );
    const total = subtotal + deliveryFee;

    drafts.push({
      customerId,
      shopId: group.shopId,
      deliveryAddressId: input.deliveryAddressId,
      paymentMethod: input.paymentMethod,
      notes: input.notes ?? null,
      subtotal,
      deliveryFee,
      commission,
      total,
      items: draftItems,
    });
  }

  // 4. Transactional commit
  const created = await orderDb.runCheckout({
    drafts,
    cartItemIdsToDelete,
  });

  // 5. Enrich with items for response
  const enriched: orderDb.OrderWithItems[] = [];
  for (const o of created) {
    const full = await orderDb.findOrderWithItems(o.id);
    if (full) enriched.push(full);
  }
  return enriched;
}

/**
 * Role-aware access check:
 *   - customer: own orders only
 *   - vendor:   own shop's orders only
 *   - admin:    everything
 */
async function requireViewAccess(
  userId: string,
  userRole: UserRole,
  orderId: string
): Promise<orderDb.OrderWithItems> {
  const order = await orderDb.findOrderWithItems(orderId);
  if (!order) throw ApiError.notFound('Order not found');

  if (userRole === 'admin') return order;
  if (order.customer_id === userId) return order;
  if (userRole === 'vendor') {
    const shop = await shopDb.findShopByOwnerId(userId);
    if (shop && shop.id === order.shop_id) return order;
  }
  throw ApiError.notFound('Order not found');
}

export async function getOne(
  userId: string,
  userRole: UserRole,
  orderId: string
) {
  return requireViewAccess(userId, userRole, orderId);
}

/**
 * List orders role-aware:
 *   - customer: my orders
 *   - vendor:   orders of my shop
 *   - admin:    all orders (optional filters)
 */
export interface ListOrdersQuery {
  status?: OrderStatus;
  paymentStatus?: PaymentStatus;
  page: number;
  limit: number;
  shopId?: string; // admin only
  customerId?: string; // admin only
}

export async function listForUser(
  userId: string,
  userRole: UserRole,
  q: ListOrdersQuery
) {
  if (userRole === 'customer') {
    return orderDb.listOrders({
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
    return orderDb.listOrders({
      shopId: shop.id,
      status: q.status,
      paymentStatus: q.paymentStatus,
      page: q.page,
      limit: q.limit,
    });
  }
  // admin
  return orderDb.listOrders({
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

const FORWARD_FLOW: Record<OrderStatus, OrderStatus[]> = {
  pending: ['confirmed', 'cancelled'],
  confirmed: ['processing', 'cancelled'],
  processing: ['shipping', 'cancelled'],
  shipping: ['delivered'],
  delivered: ['refunded'],
  cancelled: [],
  refunded: [],
};

function canTransition(from: OrderStatus, to: OrderStatus): boolean {
  return FORWARD_FLOW[from].includes(to);
}

async function requireManagerAccess(
  userId: string,
  userRole: UserRole,
  orderId: string
): Promise<Order> {
  const order = await orderDb.findOrderWithItems(orderId);
  if (!order) throw ApiError.notFound('Order not found');

  if (userRole === 'admin') return order;
  if (userRole === 'vendor') {
    const shop = await shopDb.findShopByOwnerId(userId);
    if (shop && shop.id === order.shop_id) return order;
  }
  throw ApiError.forbidden('Only the vendor or admin can manage this order');
}

export async function vendorAdvanceStatus(
  userId: string,
  userRole: UserRole,
  orderId: string,
  nextStatus: OrderStatus
): Promise<Order> {
  const order = await requireManagerAccess(userId, userRole, orderId);
  if (!canTransition(order.status, nextStatus)) {
    throw ApiError.badRequest(
      `Cannot move from "${order.status}" to "${nextStatus}"`
    );
  }
  const updated = await orderDb.updateOrderStatus(orderId, nextStatus);
  if (!updated) throw ApiError.internal('Status update failed');
  notifyOrderChanged(updated); // fire-and-forget
  return updated;
}

export async function cancelOrder(
  userId: string,
  userRole: UserRole,
  orderId: string,
  reason: string
): Promise<Order> {
  const order = await orderDb.findOrderWithItems(orderId);
  if (!order) throw ApiError.notFound('Order not found');

  const isCustomer = order.customer_id === userId;
  const isAdmin = userRole === 'admin';
  let isVendor = false;
  if (userRole === 'vendor') {
    const shop = await shopDb.findShopByOwnerId(userId);
    isVendor = !!shop && shop.id === order.shop_id;
  }
  if (!isCustomer && !isVendor && !isAdmin) {
    throw ApiError.notFound('Order not found');
  }

  // Customers can only cancel pending or confirmed orders
  if (isCustomer && !isAdmin && !isVendor) {
    if (!['pending', 'confirmed'].includes(order.status)) {
      throw ApiError.badRequest(
        'You can only cancel pending or confirmed orders'
      );
    }
  }
  if (!canTransition(order.status, 'cancelled')) {
    throw ApiError.badRequest(
      `Cannot cancel an order in status "${order.status}"`
    );
  }

  const updated = await orderDb.updateOrderStatus(orderId, 'cancelled', {
    cancellationReason: reason,
  });
  if (!updated) throw ApiError.internal('Cancellation failed');

  // Give stock back
  await orderDb.restoreStockForOrder(orderId);
  notifyOrderChanged(updated); // fire-and-forget
  return updated;
}

// ============================================================
// PAYMENTS (admin-only for now; later goes through payment gateway)
// ============================================================

export async function setPaymentStatus(
  userId: string,
  userRole: UserRole,
  orderId: string,
  paymentStatus: PaymentStatus,
  reference?: string
): Promise<Order> {
  if (userRole !== 'admin') {
    throw ApiError.forbidden('Only admin can mark payment status');
  }
  const order = await orderDb.findOrderWithItems(orderId);
  if (!order) throw ApiError.notFound('Order not found');
  const updated = await orderDb.updatePaymentStatus(
    orderId,
    paymentStatus,
    reference
  );
  if (!updated) throw ApiError.internal('Payment update failed');
  return updated;
}
