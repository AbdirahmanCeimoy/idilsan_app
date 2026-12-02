/**
 * SMS gateway — Africa's Talking STUB.
 *
 * Real implementation will:
 *   POST https://api.africastalking.com/version1/messaging
 *   headers: ApiKey, Accept: application/json
 *   body: username, to, message, from
 *
 * For now we just log + return success so the rest of the notification
 * pipeline can be tested end-to-end.
 */
import { env } from '../../config/env';

export interface SendSmsInput {
  to: string; // E.164 e.g. +252611234567
  message: string;
}

export interface SendSmsResult {
  success: boolean;
  messageId: string;
  responseBody: Record<string, unknown>;
}

export async function sendSms(input: SendSmsInput): Promise<SendSmsResult> {
  const configured = !!env.africasTalking.apiKey;
  const messageId = `SMS-${Date.now()}-${Math.random()
    .toString(36)
    .substring(2, 8)
    .toUpperCase()}`;

  // eslint-disable-next-line no-console
  console.log(
    `[SMS → ${input.to}] ${input.message} ${
      configured ? '(real call pending)' : '(stub)'
    }`
  );

  return {
    success: true,
    messageId,
    responseBody: {
      stub: !configured,
      messageId,
      to: input.to,
      length: input.message.length,
      sender: env.africasTalking.senderId,
    },
  };
}
