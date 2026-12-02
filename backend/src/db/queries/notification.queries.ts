/**
 * Notification queries — SQL for the `notifications` table.
 */
import { pool } from '../../config/database';
import { NotificationType } from '../../types/database';

export interface NotificationRow {
  id: string;
  user_id: string;
  type: NotificationType;
  title: string;
  body: string;
  data: Record<string, unknown> | null;
  is_read: boolean;
  read_at: Date | null;
  created_at: Date;
}

export async function createNotification(input: {
  userId: string;
  type: NotificationType;
  title: string;
  body: string;
  data?: Record<string, unknown>;
}): Promise<NotificationRow> {
  const r = await pool.query<NotificationRow>(
    `INSERT INTO notifications (user_id, type, title, body, data)
     VALUES ($1, $2, $3, $4, $5)
     RETURNING *`,
    [
      input.userId,
      input.type,
      input.title,
      input.body,
      input.data ? JSON.stringify(input.data) : null,
    ]
  );
  return r.rows[0];
}

export interface ListOptions {
  userId: string;
  unreadOnly?: boolean;
  type?: NotificationType;
  page: number;
  limit: number;
}

export async function listNotifications(opts: ListOptions) {
  const where: string[] = ['user_id = $1'];
  const params: unknown[] = [opts.userId];

  if (opts.unreadOnly) where.push(`is_read = FALSE`);
  if (opts.type) {
    params.push(opts.type);
    where.push(`type = $${params.length}`);
  }

  const whereSql = `WHERE ${where.join(' AND ')}`;
  const offset = (opts.page - 1) * opts.limit;

  const countRes = await pool.query<{ total: string }>(
    `SELECT COUNT(*)::text AS total FROM notifications ${whereSql}`,
    params
  );
  params.push(opts.limit);
  params.push(offset);
  const rowsRes = await pool.query<NotificationRow>(
    `SELECT * FROM notifications
     ${whereSql}
     ORDER BY created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );
  return { rows: rowsRes.rows, total: Number(countRes.rows[0].total) };
}

export async function unreadCount(userId: string): Promise<number> {
  const r = await pool.query<{ total: string }>(
    `SELECT COUNT(*)::text AS total FROM notifications
     WHERE user_id = $1 AND is_read = FALSE`,
    [userId]
  );
  return Number(r.rows[0].total);
}

export async function findNotificationById(
  id: string
): Promise<NotificationRow | null> {
  const r = await pool.query<NotificationRow>(
    'SELECT * FROM notifications WHERE id = $1 LIMIT 1',
    [id]
  );
  return r.rows[0] ?? null;
}

export async function markRead(id: string): Promise<NotificationRow | null> {
  const r = await pool.query<NotificationRow>(
    `UPDATE notifications
       SET is_read = TRUE, read_at = NOW()
     WHERE id = $1 AND is_read = FALSE
     RETURNING *`,
    [id]
  );
  return r.rows[0] ?? null;
}

export async function markAllReadForUser(userId: string): Promise<number> {
  const r = await pool.query(
    `UPDATE notifications
       SET is_read = TRUE, read_at = NOW()
     WHERE user_id = $1 AND is_read = FALSE`,
    [userId]
  );
  return r.rowCount ?? 0;
}

export async function deleteNotification(id: string): Promise<boolean> {
  const r = await pool.query('DELETE FROM notifications WHERE id = $1', [id]);
  return (r.rowCount ?? 0) > 0;
}

/**
 * Lightweight lookup used by the service to decide SMS recipient.
 */
export async function getUserPhone(userId: string): Promise<string | null> {
  const r = await pool.query<{ phone: string }>(
    'SELECT phone FROM users WHERE id = $1 LIMIT 1',
    [userId]
  );
  return r.rows[0]?.phone ?? null;
}
