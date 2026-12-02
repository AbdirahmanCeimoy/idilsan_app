import '../../../core/api/api_client.dart';
import 'cart_model.dart';

class CartRepository {
  CartRepository(this._api);
  final ApiClient _api;

  Future<CartView> getCart() async {
    final res = await _api.dio.get('/api/cart');
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Cart failed',
          statusCode: res.statusCode);
    }
    final data = (body['data'] as Map)['cart'] as Map;
    return CartView.fromJson(data.cast<String, dynamic>());
  }

  Future<void> addProduct(String productId, int quantity) async {
    final res = await _api.dio.post('/api/cart/products', data: {
      'productId': productId,
      'quantity': quantity,
    });
    _assertOk(res.data, res.statusCode);
  }

  Future<void> addRental({
    required String rentalItemId,
    required int quantity,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final res = await _api.dio.post('/api/cart/rentals', data: {
      'rentalItemId': rentalItemId,
      'quantity': quantity,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
    });
    _assertOk(res.data, res.statusCode);
  }

  Future<void> updateItem(String itemId, {int? quantity}) async {
    final res = await _api.dio.patch('/api/cart/items/$itemId', data: {
      if (quantity != null) 'quantity': quantity,
    });
    _assertOk(res.data, res.statusCode);
  }

  Future<void> removeItem(String itemId) async {
    final res = await _api.dio.delete('/api/cart/items/$itemId');
    if (res.statusCode == 204) return;
    _assertOk(res.data, res.statusCode);
  }

  Future<void> clear() async {
    final res = await _api.dio.delete('/api/cart');
    _assertOk(res.data, res.statusCode);
  }

  void _assertOk(dynamic body, int? status) {
    if (body is! Map || body['success'] != true) {
      throw ApiException(
        (body is Map ? body['error']?.toString() : null) ?? 'Cart op failed',
        statusCode: status,
      );
    }
  }
}
