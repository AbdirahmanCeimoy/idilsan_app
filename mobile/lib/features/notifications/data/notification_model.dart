/// Mirrors the notifications row returned by the backend.
///
/// Types supported by the API (see `notification.controller.ts`):
///   order_update | payment | rental_reminder | rental_overdue
///   review | promotion | system
enum NotificationType {
  orderUpdate,
  payment,
  rentalReminder,
  rentalOverdue,
  review,
  promotion,
  system,
  unknown;

  static NotificationType fromApi(String s) {
    switch (s) {
      case 'order_update':
        return NotificationType.orderUpdate;
      case 'payment':
        return NotificationType.payment;
      case 'rental_reminder':
        return NotificationType.rentalReminder;
      case 'rental_overdue':
        return NotificationType.rentalOverdue;
      case 'review':
        return NotificationType.review;
      case 'promotion':
        return NotificationType.promotion;
      case 'system':
        return NotificationType.system;
      default:
        return NotificationType.unknown;
    }
  }

  String toApi() {
    switch (this) {
      case NotificationType.orderUpdate:
        return 'order_update';
      case NotificationType.payment:
        return 'payment';
      case NotificationType.rentalReminder:
        return 'rental_reminder';
      case NotificationType.rentalOverdue:
        return 'rental_overdue';
      case NotificationType.review:
        return 'review';
      case NotificationType.promotion:
        return 'promotion';
      case NotificationType.system:
        return 'system';
      case NotificationType.unknown:
        return 'unknown';
    }
  }
}

class NotificationModel {
  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.data,
    required this.isRead,
    required this.readAt,
    required this.createdAt,
  });

  NotificationModel copyWith({bool? isRead, DateTime? readAt}) =>
      NotificationModel(
        id: id,
        type: type,
        title: title,
        body: body,
        data: data,
        isRead: isRead ?? this.isRead,
        readAt: readAt ?? this.readAt,
        createdAt: createdAt,
      );

  factory NotificationModel.fromJson(Map<String, dynamic> j) =>
      NotificationModel(
        id: j['id'] as String,
        type: NotificationType.fromApi(j['type'] as String? ?? ''),
        title: j['title'] as String? ?? '',
        body: j['body'] as String? ?? '',
        data: (j['data'] is Map)
            ? Map<String, dynamic>.from(j['data'] as Map)
            : <String, dynamic>{},
        isRead: j['is_read'] as bool? ?? false,
        readAt: j['read_at'] != null
            ? DateTime.tryParse(j['read_at'] as String)
            : null,
        createdAt:
            DateTime.tryParse(j['created_at'] as String? ?? '') ?? DateTime.now(),
      );
}
