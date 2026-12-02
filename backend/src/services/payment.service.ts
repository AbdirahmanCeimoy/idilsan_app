/**
 * Payment service — orchestrates the ledger + gateway stubs.
 *
 * Flow (EVC / Hormuud):
 *   1. Customer calls `initiate` with {orderId or rentalId, method, phone}
 *   2. Service validates ownership + unpaid status
 *   3. Service calls the right gateway stub → gets transaction id
 *   4. Payment row inserted with status='pending' + external_reference
 *   5. In production: gateway webhook calls `confirm` with final status
 *      In dev: admin or test endpoint calls `confirm` to simulate success
 *
 * Flow (cash):
 *   - No gateway call. Payment row inserted pending. Vendor marks delivered
 *     and admin confirms on delivery.
 *
 * Flow (bank):
 *   - Same as cash — admin confirms after seeing the transfer.
 */
import { ApiError } from '../utils/apiError';
import * as paymentDb from '../db/queries/payment.queries';
import * as orderDb from '../db/queries/order.queries';
import * as rentalDb from '../db/queries/rental.queries';
import * as shopDb from '../db/queries/shop.queries';
import * as notif from './notification.service';
import { initiateEvcPayment } from './gateways/evc.gateway';
import { initiateHormuudPayment } from './gateways/hormuud.gateway';
import { UserRole } from '../types/database';

export interface InitiateInput {
  orderId?: string;
  rentalId?: string;
  method: 'evc' | 'hormuud' | 'cash' | 'bank';
  phone?: string; // required for evc/hormuud
}

export async function initiate(userId: string, input: InitiateInput) {
  if (!input.orderId && !input.rentalId) {
    throw ApiError.badRequest('orderId or rentalId required');
  }
  if (input.orderId && input.rentalId) {
    throw ApiError.badRequest('Cannot pay for both at once');
  }
  if (
    (input.method === 'evc' || input.method === 'hormuud') &&
    !input.phone
  ) {
    throw ApiError.badRequest(`Phone required for ${input.method}`);
  }

  let amount = 0;
  let commission = 0;

  if (input.orderId) {
    const order = await orderDb.findOrderWithItems(input.orderId);
    if (!order) throw ApiError.notFound('Order not found');
    if (order.customer_id !== userId) throw ApiError.forbidden();
    if (order.payment_status === 'paid') {
      throw ApiError.badRequest('Order already paid');
    }
    if (order.status === 'cancelled' || order.status === 'refunded') {
      throw ApiError.badRequest(`Cannot pay a ${order.status} order`);
    }
    const existing = await paymentDb.findPendingForOrder(input.orderId);
    if (existing) {
      throw ApiError.conflict(
        `A pending payment already exists (ref ${existing.payment_number})`
      );
    }
    amount = Number(order.total);
    commission = Number(order.commission);
  } else if (input.rentalId) {
    const rental = await rentalDb.findRentalById(input.rentalId);
    if (!rental) throw ApiError.notFound('Rental not found');
    if (rental.customer_id !== userId) throw ApiError.forbidden();
    if (rental.payment_status === 'fully_paid') {
      throw ApiError.badRequest('Rental already paid');
    }
    if (rental.status === 'cancelled') {
      throw ApiError.badRequest('Cannot pay a cancelled rental');
    }
    const existing = await paymentDb.findPendingForRental(input.rentalId);
    if (existing) {
      throw ApiError.conflict(
        `A pending payment already exists (ref ${existing.payment_number})`
      );
    }
    amount = Number(rental.total);
    commission = Number(rental.commission);
  }

  // Create pending payment first so we have a payment_number for the gateway
  const payment = await paymentDb.createPayment({
    userId,
    orderId: input.orderId,
    rentalId: input.rentalId,
    amount,
    commission,
    method: input.method,
  });

  // Gateway call for electronic methods
  let externalReference: string | undefined;
  let externalResponse: Record<string, unknown> | undefined;

  if (input.method === 'evc') {
    const r = await initiateEvcPayment({
      customerPhone: input.phone!,
      amount,
      paymentNumber: payment.payment_number,
    });
    if (!r.success) {
      await paymentDb.markPaymentFailed(payment.id, 'Gateway error');
      throw ApiError.internal('EVC gateway failed');
    }
    externalReference = r.transactionId;
    externalResponse = r.responseBody;
  } else if (input.method === 'hormuud') {
    const r = await initiateHormuudPayment({
      customerPhone: input.phone!,
      amount,
      paymentNumber: payment.payment_number,
    });
    if (!r.success) {
      await paymentDb.markPaymentFailed(payment.id, 'Gateway error');
      throw ApiError.internal('Hormuud gateway failed');
    }
    externalReference = r.transactionId;
    externalResponse = r.responseBody;
  }

  // Persist the external ref (still pending — webhook / confirm finishes it)
  if (externalReference) {
    return paymentDb.updatePaymentExternalRef(
      payment.id,
      externalReference,
      externalResponse ?? {}
    );
  }
  return payment;
}

export async function confirm(
  userId: string,
  userRole: UserRole,
  paymentId: string,
  externalReference?: string
) {
  // Who can confirm:
  //   - admin always
  //   - customer may confirm own CASH / BANK payment (trust-based for demo)
  //   - e-wallet confirms would arrive via webhook in real life (admin role used for now)
  const payment = await paymentDb.findPaymentById(paymentId);
  if (!payment) throw ApiError.notFound('Payment not found');
  if (payment.status !== 'pending') {
    throw ApiError.badRequest(`Payment is ${payment.status}`);
  }

  if (userRole !== 'admin' && payment.user_id !== userId) {
    throw ApiError.forbidden();
  }
  // Customer may self-confirm only for offline methods (cash/bank) they arranged
  if (userRole !== 'admin' && !['cash', 'bank'].includes(payment.method)) {
    throw ApiError.forbidden('Only admin can confirm electronic payments');
  }

  const confirmed = await paymentDb.markPaymentCompleted(
    paymentId,
    externalReference
  );
  if (!confirmed) throw ApiError.internal('Confirmation failed');
  notif
    .emitPaymentEvent(
      confirmed.user_id,
      'completed',
      Number(confirmed.amount),
      confirmed.payment_number
    )
    .catch(() => {});
  return confirmed;
}

export async function fail(
  userId: string,
  userRole: UserRole,
  paymentId: string,
  reason: string
) {
  if (userRole !== 'admin') throw ApiError.forbidden();
  const payment = await paymentDb.findPaymentById(paymentId);
  if (!payment) throw ApiError.notFound('Payment not found');
  if (payment.status !== 'pending') {
    throw ApiError.badRequest(`Payment is ${payment.status}`);
  }
  const r = await paymentDb.markPaymentFailed(paymentId, reason);
  if (!r) throw ApiError.internal();
  notif
    .emitPaymentEvent(r.user_id, 'failed', Number(r.amount), r.payment_number)
    .catch(() => {});
  return r;
}

export async function refund(
  userId: string,
  userRole: UserRole,
  paymentId: string
) {
  if (userRole !== 'admin') throw ApiError.forbidden();
  const r = await paymentDb.markPaymentRefunded(paymentId);
  if (!r) throw ApiError.badRequest('Payment is not in completed status');
  notif
    .emitPaymentEvent(r.user_id, 'refunded', Number(r.amount), r.payment_number)
    .catch(() => {});
  return r;
}

export interface ListQuery {
  status?: paymentDb.PaymentRow['status'];
  method?: paymentDb.PaymentRow['method'];
  page: number;
  limit: number;
  shopId?: string; // admin only
}

export async function listForUser(
  userId: string,
  userRole: UserRole,
  q: ListQuery
) {
  if (userRole === 'customer') {
    return paymentDb.listPayments({
      userId,
      status: q.status,
      method: q.method,
      page: q.page,
      limit: q.limit,
    });
  }
  if (userRole === 'vendor') {
    const shop = await shopDb.findShopByOwnerId(userId);
    if (!shop) return { rows: [], total: 0 };
    return paymentDb.listPayments({
      shopId: shop.id,
      status: q.status,
      method: q.method,
      page: q.page,
      limit: q.limit,
    });
  }
  return paymentDb.listPayments({
    shopId: q.shopId,
    status: q.status,
    method: q.method,
    page: q.page,
    limit: q.limit,
  });
}

export async function getOne(
  userId: string,
  userRole: UserRole,
  paymentId: string
) {
  const payment = await paymentDb.findPaymentById(paymentId);
  if (!payment) throw ApiError.notFound('Payment not found');
  if (userRole === 'admin') return payment;
  if (payment.user_id === userId) return payment;
  if (userRole === 'vendor') {
    // check the related order/rental belongs to the vendor's shop
    const shop = await shopDb.findShopByOwnerId(userId);
    if (shop) {
      if (payment.order_id) {
        const o = await orderDb.findOrderWithItems(payment.order_id);
        if (o && o.shop_id === shop.id) return payment;
      }
      if (payment.rental_id) {
        const r = await rentalDb.findRentalById(payment.rental_id);
        if (r && r.shop_id === shop.id) return payment;
      }
    }
  }
  throw ApiError.notFound('Payment not found');
}
