import '../../../core/api/api_client.dart';
import 'notification_model.dart';

class NotificationRepository {
  NotificationRepository(this._api);
  final ApiClient _api;

  Future<List<NotificationModel>> list({
    int page = 1,
    int limit = 30,
    bool? unreadOnly,
    NotificationType? type,
  }) async {
    final res = await _api.dio.get('/api/notifications', queryParameters: {
      'page': page,
      'limit': limit,
      if (unreadOnly == true) 'unreadOnly': true,
      if (type != null && type != NotificationType.unknown)
        'type': type.toApi(),
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load notifications');
    }
    final data = body['data'] as Map;
    final rows = (data['notifications'] as List? ?? const []);
    return rows
        .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<int> unreadCount() async {
    final res = await _api.dio.get('/api/notifications/unread-count');
    final body = res.data as Map;
    if (body['success'] != true) return 0;
    final data = body['data'] as Map;
    return (data['unreadCount'] as num?)?.toInt() ?? 0;
  }

  Future<void> markRead(String id) async {
    await _api.dio.patch('/api/notifications/$id/read');
  }

  Future<int> markAllRead() async {
    final res = await _api.dio.patch('/api/notifications/read-all');
    final body = res.data as Map;
    if (body['success'] != true) return 0;
    final data = body['data'] as Map;
    return (data['markedRead'] as num?)?.toInt() ?? 0;
  }

  Future<void> delete(String id) async {
    await _api.dio.delete('/api/notifications/$id');
  }
}
