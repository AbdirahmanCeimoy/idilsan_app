/**
 * Hormuud (WAAFI) gateway — STUB.
 *
 * Mirrors the EVC stub. Real implementation would POST to Hormuud's
 * payment endpoint and handle their callback signature.
 */
import { env } from '../../config/env';

export interface HormuudInitiateInput {
  customerPhone: string;
  amount: number;
  paymentNumber: string;
}

export interface HormuudInitiateResult {
  success: boolean;
  transactionId: string;
  responseBody: Record<string, unknown>;
}

export async function initiateHormuudPayment(
  input: HormuudInitiateInput
): Promise<HormuudInitiateResult> {
  const configured = !!env.hormuud?.apiUrl;

  const transactionId = `HRM-${Date.now()}-${Math.random()
    .toString(36)
    .substring(2, 8)
    .toUpperCase()}`;

  return {
    success: true,
    transactionId,
    responseBody: {
      stub: !configured,
      transactionId,
      customerPhone: input.customerPhone,
      amount: input.amount,
      merchantRef: input.paymentNumber,
      note: configured
        ? 'Real Hormuud call not yet implemented; returning stub ok'
        : 'Hormuud credentials missing (HORMUUD_* env vars); running in stub mode',
    },
  };
}
