import '../../../core/api/api_client.dart';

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
}
