import '../../../core/api/api_client.dart';
import '../../catalog/data/product_model.dart';
import '../../catalog/data/rental_item_model.dart';
import 'shop_model.dart';

class ShopRepository {
  ShopRepository(this._api);
  final ApiClient _api;

  Future<ShopModel> getById(String id) async {
    final res = await _api.dio.get('/api/shops/$id');
    final body = res.data as Map;
    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load shop');
    }
    final data = body['data'] as Map;
    return ShopModel.fromJson(data['shop'] as Map<String, dynamic>);
  }

  /// Current vendor's shop. Throws if the signed-in user has no shop.
  Future<ShopModel> getMine() async {
    final res = await _api.dio.get('/api/shops/me');
    final body = res.data as Map;
    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load my shop');
    }
    final data = body['data'] as Map;
    return ShopModel.fromJson(data['shop'] as Map<String, dynamic>);
  }

  /// Register a shop for the signed-in user. Phone must be Somali format
  /// (+2526XXXXXXXX or 06XXXXXXXX). Returns the created shop.
  Future<ShopModel> register({
    required String name,
    required String phone,
    required String city,
    String? description,
    String? whatsapp,
    String? email,
    String? district,
    String? street,
  }) async {
    final res = await _api.dio.post('/api/shops', data: {
      'name': name,
      'phone': phone,
      'city': city,
      if (description != null && description.isNotEmpty)
        'description': description,
      if (whatsapp != null && whatsapp.isNotEmpty) 'whatsapp': whatsapp,
      if (email != null && email.isNotEmpty) 'email': email,
      if (district != null && district.isNotEmpty) 'district': district,
      if (street != null && street.isNotEmpty) 'street': street,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(
          (body['error'] ?? body['message'])?.toString() ??
              'Failed to create shop',
          statusCode: res.statusCode);
    }
    final data = body['data'] as Map;
    return ShopModel.fromJson(data['shop'] as Map<String, dynamic>);
  }

  Future<List<ShopModel>> list({String? city, int page = 1, int limit = 20}) async {
    final res = await _api.dio.get('/api/shops', queryParameters: {
      'page': page,
      'limit': limit,
      if (city != null) 'city': city,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load shops');
    }
    final data = body['data'] as Map;
    final rows = (data['shops'] as List? ?? const []);
    return rows
        .map((e) => ShopModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ProductModel>> productsByShop(String shopId,
      {int page = 1, int limit = 30}) async {
    final res = await _api.dio.get('/api/products', queryParameters: {
      'shopId': shopId,
      'page': page,
      'limit': limit,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load products');
    }
    final data = body['data'] as Map;
    final rows = (data['products'] as List? ?? const []);
    return rows
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<RentalItemModel>> rentalsByShop(String shopId,
      {int page = 1, int limit = 30}) async {
    final res = await _api.dio.get('/api/rental-items', queryParameters: {
      'shopId': shopId,
      'page': page,
      'limit': limit,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load rentals');
    }
    final data = body['data'] as Map;
    final rows = (data['rentalItems'] as List? ?? data['items'] as List? ?? const []);
    return rows
        .map((e) => RentalItemModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
