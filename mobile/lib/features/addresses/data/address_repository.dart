import '../../../core/api/api_client.dart';
import 'address_model.dart';

class AddressRepository {
  AddressRepository(this._api);
  final ApiClient _api;

  Future<List<AddressModel>> list() async {
    final res = await _api.dio.get('/api/addresses');
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'List failed',
          statusCode: res.statusCode);
    }
    final rows =
        ((body['data'] as Map)['addresses'] as List).cast<Map<String, dynamic>>();
    return rows.map(AddressModel.fromJson).toList();
  }

  Future<AddressModel> create({
    required String label,
    required String city,
    String? district,
    String? street,
    String? landmark,
    double? latitude,
    double? longitude,
  }) async {
    final res = await _api.dio.post('/api/addresses', data: {
      'label': label,
      'city': city,
      if (district != null) 'district': district,
      if (street != null) 'street': street,
      if (landmark != null) 'landmark': landmark,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Create failed',
          statusCode: res.statusCode);
    }
    return AddressModel.fromJson(
      ((body['data'] as Map)['address'] as Map).cast<String, dynamic>(),
    );
  }

  Future<void> setDefault(String id) async {
    final res = await _api.dio.patch('/api/addresses/$id/set-default');
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Set-default failed',
          statusCode: res.statusCode);
    }
  }
}
