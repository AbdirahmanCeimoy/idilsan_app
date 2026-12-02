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
  }) async {
    final res = await _api.dio.get('/api/products', queryParameters: {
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
}
