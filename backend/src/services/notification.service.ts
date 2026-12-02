/**
 * Notification service — dispatches notifications on domain events.
 *
 * Every notify() call does three things in parallel:
 *   1. Insert an in-app notification row (durable, listable)
 *   2. Send an SMS to the user's phone (via gateway)
 *   3. Send a push notification (via gateway)
 *
 * Failures in SMS / Push are swallowed so they never break the triggering
 * domain action (checkout, status change, etc.). Only the DB insert failing
 * is rethrown.
 *
 * Called from other services (order.service, payment.service, rental.service)
 * via the thin `emit*` helpers exposed at the bottom of this file. Those
 * helpers are safe to call "fire-and-forget".
 */
import * as notifDb from '../db/queries/notification.queries';
import { sendSms } from './gateways/sms.gateway';
import { sendPush } from './gateways/push.gateway';
import { NotificationType, Order, Rental } from '../types/database';

interface NotifyInput {
  userId: string;
  type: NotificationType;
  title: string;
  body: string;
  data?: Record<string, unknown>;
  sendSms?: boolean;
  sendPush?: boolean;
}

export async function notify(input: NotifyInput) {
  // DB insert first (must succeed)
  const row = await notifDb.createNotification({
    userId: input.userId,
    type: input.type,
    title: input.title,
    body: input.body,
    data: input.data,
  });

  // External channels — fire-and-forget
  if (input.sendSms !== false) {
    const phone = await notifDb.getUserPhone(input.userId);
    if (phone) {
      sendSms({ to: phone, message: `${input.title}: ${input.body}` }).catch(
        (err) => console.error('SMS send failed:', err)
      );
    }
  }
  if (input.sendPush !== false) {
    sendPush({
      userId: input.userId,
      title: input.title,
      body: input.body,
      data: input.data as Record<string, string> | undefined,
    }).catch((err) => console.error('Push send failed:', err));
  }

  return row;
}

// ============================================================
// READ / LIST (for the API)
// ============================================================

export async function listMine(
  userId: string,
  opts: {
    unreadOnly?: boolean;
    type?: NotificationType;
    page: number;
    limit: number;
  }
) {
  return notifDb.listNotifications({ userId, ...opts });
}

export async function unreadCount(userId: string) {
  return notifDb.unreadCount(userId);
}

export async function markRead(userId: string, id: string) {
  const existing = await notifDb.findNotificationById(id);
  if (!existing || existing.user_id !== userId) {
    return null;
  }
  const r = await notifDb.markRead(id);
  // If it was already read, return the row as-is
  return r ?? existing;
}

export async function markAllRead(userId: string) {
  return notifDb.markAllReadForUser(userId);
}

export async function remove(userId: string, id: string): Promise<boolean> {
  const existing = await notifDb.findNotificationById(id);
  if (!existing || existing.user_id !== userId) return false;
  return notifDb.deleteNotification(id);
}

// ============================================================
// DOMAIN EVENT HELPERS — called from other services
// ============================================================

/**
 * Called after order status transitions.
 * Both customer AND the shop's vendor get a notification.
 */
export async function emitOrderStatusChanged(
  order: Order,
  vendorUserId: string | null
) {
  const titleFor = (role: 'customer' | 'vendor'): string => {
    const r = role === 'customer' ? 'Your order' : 'Order';
    switch (order.status) {
      case 'confirmed':
        return `${r} confirmed`;
      case 'processing':
        return `${r} is being prepared`;
      case 'shipping':
        return `${r} is on the way`;
      case 'delivered':
        return `${r} delivered`;
      case 'cancelled':
        return `${r} cancelled`;
      case 'refunded':
        return `${r} refunded`;
      default:
        return `${r} update`;
    }
  };

  await notify({
    userId: order.customer_id,
    type: 'order_update',
    title: titleFor('customer'),
    body: `Order ${order.order_number} is now ${order.status}.`,
    data: { orderId: order.id, orderNumber: order.order_number, status: order.status },
  }).catch((e) => console.error('order notify (customer) failed:', e));

  if (vendorUserId && vendorUserId !== order.customer_id) {
    await notify({
      userId: vendorUserId,
      type: 'order_update',
      title: titleFor('vendor'),
      body: `Order ${order.order_number} is now ${order.status}.`,
      data: { orderId: order.id, orderNumber: order.order_number, status: order.status },
    }).catch((e) => console.error('order notify (vendor) failed:', e));
  }
}

/**
 * Called after payment status changes.
 */
export async function emitPaymentEvent(
  userId: string,
  status: 'completed' | 'failed' | 'refunded',
  amount: number,
  paymentNumber: string
) {
  const titleMap = {
    completed: 'Payment received',
    failed: 'Payment failed',
    refunded: 'Payment refunded',
  };
  const bodyMap = {
    completed: `We received your payment of $${amount.toFixed(2)} (ref ${paymentNumber}).`,
    failed: `Your payment of $${amount.toFixed(2)} did not go through (ref ${paymentNumber}).`,
    refunded: `$${amount.toFixed(2)} has been refunded (ref ${paymentNumber}).`,
  };
  await notify({
    userId,
    type: 'payment',
    title: titleMap[status],
    body: bodyMap[status],
    data: { paymentNumber, status, amount },
  }).catch((e) => console.error('payment notify failed:', e));
}

/**
 * Called when a rental approaches its end date — "return by tomorrow".
 * Triggered by a cron or by markReturn/markPickup flows.
 */
export async function emitRentalReminder(rental: Rental) {
  await notify({
    userId: rental.customer_id,
    type: 'rental_reminder',
    title: 'Rental ending soon',
    body: `Return ${rental.item_name} by ${new Date(rental.end_date).toLocaleDateString()}.`,
    data: { rentalId: rental.id, rentalNumber: rental.rental_number },
  }).catch((e) => console.error('rental reminder failed:', e));
}

/**
 * Called when a rental has passed its end date and not been returned.
 */
export async function emitRentalOverdue(rental: Rental) {
  await notify({
    userId: rental.customer_id,
    type: 'rental_overdue',
    title: 'Rental overdue',
    body: `${rental.item_name} is overdue. Late fees are accruing.`,
    data: { rentalId: rental.id, rentalNumber: rental.rental_number },
  }).catch((e) => console.error('rental overdue failed:', e));
}

/**
 * Called when someone leaves a review on a vendor's item.
 */
export async function emitNewReview(
  vendorUserId: string,
  rating: number,
  itemName: string
) {
  await notify({
    userId: vendorUserId,
    type: 'review',
    title: 'New review',
    body: `${itemName} received a ${rating}-star review.`,
    data: { rating, itemName },
  }).catch((e) => console.error('review notify failed:', e));
}
