/**
 * Push notification gateway — Firebase Cloud Messaging STUB.
 *
 * Real implementation will use firebase-admin SDK:
 *   admin.messaging().send({ token, notification: { title, body }, data })
 *
 * For now, token management is not in the users table yet — we'll add a
 * device_tokens table in a later iteration. Right now this just logs.
 */
import { env } from '../../config/env';

export interface SendPushInput {
  userId: string;
  title: string;
  body: string;
  data?: Record<string, string>;
}

export interface SendPushResult {
  success: boolean;
  messageId: string;
  responseBody: Record<string, unknown>;
}

export async function sendPush(input: SendPushInput): Promise<SendPushResult> {
  const configured = !!env.firebase.projectId;
  const messageId = `FCM-${Date.now()}-${Math.random()
    .toString(36)
    .substring(2, 8)
    .toUpperCase()}`;

  // eslint-disable-next-line no-console
  console.log(
    `[PUSH → user ${input.userId}] ${input.title}: ${input.body} ${
      configured ? '(real call pending)' : '(stub)'
    }`
  );

  return {
    success: true,
    messageId,
    responseBody: {
      stub: !configured,
      messageId,
      userId: input.userId,
      title: input.title,
      body: input.body,
      data: input.data,
    },
  };
}
