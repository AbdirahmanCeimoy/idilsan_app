import '../../../core/api/api_client.dart';
import 'category_model.dart';
import 'product_model.dart';
import 'rental_item_model.dart';

class CatalogRepository {
  CatalogRepository(this._api);
  final ApiClient _api;

  Future<List<CategoryModel>> categories({String? type}) async {
    final res = await _api.dio.get('/api/categories', queryParameters: {
      if (type != null) 'type': type,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'List failed',
          statusCode: res.statusCode);
    }
    final list = ((body['data'] as Map)['categories'] as List)
        .cast<Map<String, dynamic>>();
    return list.map(CategoryModel.fromJson).toList();
  }

  Future<List<ProductModel>> products({
    int page = 1,
    int limit = 20,
    String? categoryId,
    String? search,
    double? minPrice,
    double? maxPrice,
  }) async {
    final res = await _api.dio.get('/api/products', queryParameters: {
      'page': page,
      'limit': limit,
      if (categoryId != null) 'categoryId': categoryId,
      if (search != null && search.isNotEmpty) 'search': search,
      if (minPrice != null) 'minPrice': minPrice,
      if (maxPrice != null) 'maxPrice': maxPrice,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'List failed',
          statusCode: res.statusCode);
    }
    final list = ((body['data'] as Map)['products'] as List)
        .cast<Map<String, dynamic>>();
    return list.map(ProductModel.fromJson).toList();
  }

  Future<List<RentalItemModel>> rentalItems({
    int page = 1,
    int limit = 20,
    String? categoryId,
    String? search,
  }) async {
    final res = await _api.dio.get('/api/rental-items', queryParameters: {
      'page': page,
      'limit': limit,
      if (categoryId != null) 'categoryId': categoryId,
      if (search != null && search.isNotEmpty) 'search': search,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'List failed',
          statusCode: res.statusCode);
    }
    final list = ((body['data'] as Map)['rentalItems'] as List)
        .cast<Map<String, dynamic>>();
    return list.map(RentalItemModel.fromJson).toList();
  }

  /// Vendor create product. Returns the created row id.
  Future<String> createProduct({
    required String categoryId,
    required String name,
    required double price,
    required String unit,
    required int stock,
    required int minOrder,
    required String condition,
    String? description,
    List<String>? images,
  }) async {
    final res = await _api.dio.post('/api/products', data: {
      'categoryId': categoryId,
      'name': name,
      'price': price,
      'unit': unit,
      'stock': stock,
      'minOrder': minOrder,
      'condition': condition,
      if (description != null && description.isNotEmpty)
        'description': description,
      if (images != null && images.isNotEmpty) 'images': images,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Create failed',
          statusCode: res.statusCode);
    }
    final p = (body['data'] as Map)['product'] as Map;
    return p['id'] as String;
  }

  /// Vendor's own products — backend filters by shop via JWT.
  Future<List<ProductModel>> myProducts({int page = 1, int limit = 50}) async {
    final res = await _api.dio.get('/api/products/mine', queryParameters: {
      'page': page,
      'limit': limit,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'List failed',
          statusCode: res.statusCode);
    }
    final rows = ((body['data'] as Map)['products'] as List)
        .cast<Map<String, dynamic>>();
    return rows.map(ProductModel.fromJson).toList();
  }

  /// Vendor update own product. Pass only the fields you want to change.
  Future<void> updateProduct(
    String id, {
    String? categoryId,
    String? name,
    double? price,
    String? unit,
    int? stock,
    int? minOrder,
    String? condition,
    String? description,
    bool? isActive,
    List<String>? images,
  }) async {
    final payload = <String, dynamic>{
      if (categoryId != null) 'categoryId': categoryId,
      if (name != null) 'name': name,
      if (price != null) 'price': price,
      if (unit != null) 'unit': unit,
      if (stock != null) 'stock': stock,
      if (minOrder != null) 'minOrder': minOrder,
      if (condition != null) 'condition': condition,
      if (description != null) 'description': description,
      if (isActive != null) 'isActive': isActive,
      if (images != null) 'images': images,
    };
    if (payload.isEmpty) return;
    final res = await _api.dio.patch('/api/products/$id', data: payload);
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Update failed',
          statusCode: res.statusCode);
    }
  }

  Future<void> deleteProduct(String id) async {
    final res = await _api.dio.delete('/api/products/$id');
    if (res.statusCode != null &&
        res.statusCode! >= 400 &&
        res.statusCode! < 600) {
      final body = res.data as Map?;
      throw ApiException(
          (body?['error'] ?? body?['message'])?.toString() ?? 'Delete failed',
          statusCode: res.statusCode);
    }
  }

  // ========================================================
  // RENTAL ITEMS (vendor)
  // ========================================================

  Future<List<RentalItemModel>> myRentalItems({
    int page = 1,
    int limit = 50,
  }) async {
    final res = await _api.dio.get('/api/rental-items/mine', queryParameters: {
      'page': page,
      'limit': limit,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'List failed',
          statusCode: res.statusCode);
    }
    final rows = ((body['data'] as Map)['rentalItems'] as List)
        .cast<Map<String, dynamic>>();
    return rows.map(RentalItemModel.fromJson).toList();
  }

  Future<String> createRentalItem({
    required String categoryId,
    required String name,
    required double dailyRate,
    required double deposit,
    required int quantity,
    required String condition,
    required bool requiresOperator,
    String? description,
    List<String>? images,
  }) async {
    final res = await _api.dio.post('/api/rental-items', data: {
      'categoryId': categoryId,
      'name': name,
      'dailyRate': dailyRate,
      'deposit': deposit,
      'quantity': quantity,
      'condition': condition,
      'requiresOperator': requiresOperator,
      if (description != null && description.isNotEmpty)
        'description': description,
      if (images != null && images.isNotEmpty) 'images': images,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Create failed',
          statusCode: res.statusCode);
    }
    final r = (body['data'] as Map)['rentalItem'] as Map;
    return r['id'] as String;
  }

  Future<void> updateRentalItem(
    String id, {
    String? categoryId,
    String? name,
    double? dailyRate,
    double? deposit,
    int? quantity,
    String? condition,
    bool? requiresOperator,
    String? description,
    bool? isActive,
    List<String>? images,
  }) async {
    final payload = <String, dynamic>{
      if (categoryId != null) 'categoryId': categoryId,
      if (name != null) 'name': name,
      if (dailyRate != null) 'dailyRate': dailyRate,
      if (deposit != null) 'deposit': deposit,
      if (quantity != null) 'quantity': quantity,
      if (condition != null) 'condition': condition,
      if (requiresOperator != null) 'requiresOperator': requiresOperator,
      if (description != null) 'description': description,
      if (isActive != null) 'isActive': isActive,
      if (images != null) 'images': images,
    };
    if (payload.isEmpty) return;
    final res = await _api.dio.patch('/api/rental-items/$id', data: payload);
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Update failed',
          statusCode: res.statusCode);
    }
  }

  Future<void> deleteRentalItem(String id) async {
    final res = await _api.dio.delete('/api/rental-items/$id');
    if (res.statusCode != null &&
        res.statusCode! >= 400 &&
        res.statusCode! < 600) {
      final body = res.data as Map?;
      throw ApiException(
          (body?['error'] ?? body?['message'])?.toString() ?? 'Delete failed',
          statusCode: res.statusCode);
    }
  }
}
