/**
 * EVC Plus gateway — STUB.
 *
 * Real integration would:
 *   1. POST to https://api.evcplus.so/... with merchant creds + customer phone + amount
 *   2. Return a transaction id + status (pending until customer confirms on handset)
 *   3. Receive webhook when customer confirms → verify signature → mark completed
 *
 * For development, we skip step 1 and 3; we just mint a fake reference so
 * the rest of the flow can be tested end-to-end.
 */
import { env } from '../../config/env';

export interface EvcInitiateInput {
  customerPhone: string;
  amount: number;
  paymentNumber: string; // our payment_number — acts as merchant reference
}

export interface EvcInitiateResult {
  success: boolean;
  transactionId: string;
  responseBody: Record<string, unknown>;
}

export async function initiateEvcPayment(
  input: EvcInitiateInput
): Promise<EvcInitiateResult> {
  // TODO: replace with real HTTP call once EVC Plus credentials are issued.
  // if (!env.evc.apiUrl) throw new Error('EVC not configured');

  const configured = !!env.evc?.apiUrl;

  const transactionId = `EVC-${Date.now()}-${Math.random()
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
        ? 'Real EVC call not yet implemented; returning stub ok'
        : 'EVC credentials missing (EVC_* env vars); running in stub mode',
    },
  };
}
