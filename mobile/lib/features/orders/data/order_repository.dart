import '../../../core/api/api_client.dart';
import 'order_model.dart';

class OrderRepository {
  OrderRepository(this._api);
  final ApiClient _api;

  /// Returns the raw list of created orders (one per shop).
  Future<List<Map<String, dynamic>>> checkout({
    required String deliveryAddressId,
    required String paymentMethod,
    String? notes,
  }) async {
    final res = await _api.dio.post('/api/orders/checkout', data: {
      'deliveryAddressId': deliveryAddressId,
      'paymentMethod': paymentMethod,
      if (notes != null) 'notes': notes,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Checkout failed',
          statusCode: res.statusCode);
    }
    final orders = ((body['data'] as Map)['orders'] as List)
        .cast<Map<String, dynamic>>();
    return orders;
  }

  Future<List<OrderModel>> list({
    int page = 1,
    int limit = 20,
    String? status,
  }) async {
    final res = await _api.dio.get('/api/orders', queryParameters: {
      'page': page,
      'limit': limit,
      if (status != null) 'status': status,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'List failed',
          statusCode: res.statusCode);
    }
    final rows = ((body['data'] as Map)['orders'] as List)
        .cast<Map<String, dynamic>>();
    return rows.map(OrderModel.fromJson).toList();
  }

  Future<OrderModel> getById(String id) async {
    final res = await _api.dio.get('/api/orders/$id');
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Get failed',
          statusCode: res.statusCode);
    }
    final data = ((body['data'] as Map)['order'] as Map).cast<String, dynamic>();
    return OrderModel.fromJson(data);
  }

  Future<OrderModel> cancel(String id, String reason) async {
    final res = await _api.dio.patch('/api/orders/$id/cancel', data: {
      'reason': reason,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Cancel failed',
          statusCode: res.statusCode);
    }
    final data = ((body['data'] as Map)['order'] as Map).cast<String, dynamic>();
    return OrderModel.fromJson(data);
  }

  /// Vendor/admin — advance order status to the next step.
  Future<OrderModel> advanceStatus(String id, String status) async {
    final res = await _api.dio.patch(
      '/api/orders/$id/status',
      data: {'status': status},
    );
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(
        body['error']?.toString() ?? 'Status update failed',
        statusCode: res.statusCode,
      );
    }
    final data = ((body['data'] as Map)['order'] as Map).cast<String, dynamic>();
    return OrderModel.fromJson(data);
  }
}
