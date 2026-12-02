import 'package:dio/dio.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/auth_storage.dart';
import 'user_model.dart';

class AuthRepository {
  AuthRepository(this._api, this._storage);
  final ApiClient _api;
  final AuthStorage _storage;

  Future<Map<String, dynamic>> register({
    required String phone,
    required String name,
    required String password,
    String role = 'customer',
  }) async {
    final res = await _api.dio.post('/api/auth/register', data: {
      'phone': phone,
      'name': name,
      'password': password,
      'role': role,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Register failed',
          statusCode: res.statusCode);
    }
    final data = body['data'] as Map;
    // In dev mode the OTP is returned in the response; in prod it's SMS-only.
    return {'user': data['user'], 'otp': data['otp']};
  }

  Future<AuthSession> verifyOtp({
    required String phone,
    required String code,
  }) async {
    final res = await _api.dio.post('/api/auth/verify-otp', data: {
      'phone': phone,
      'code': code,
    });
    return _consumeSessionResponse(res);
  }

  Future<AuthSession> login({
    required String phone,
    required String password,
  }) async {
    final res = await _api.dio.post('/api/auth/login', data: {
      'phone': phone,
      'password': password,
    });
    return _consumeSessionResponse(res);
  }

  Future<void> logout() async {
    final refresh = _storage.refreshToken;
    if (refresh != null) {
      try {
        await _api.dio
            .post('/api/auth/logout', data: {'refreshToken': refresh});
      } catch (_) {/* ignore — we still clear local */}
    }
    await _storage.clear();
  }

  Future<UserModel> me() async {
    final res = await _api.dio.get('/api/auth/me');
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'me failed',
          statusCode: res.statusCode);
    }
    final user = (body['data'] as Map)['user'] as Map;
    return UserModel.fromJson(user.cast<String, dynamic>());
  }

  Future<AuthSession> _consumeSessionResponse(Response res) async {
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Auth failed',
          statusCode: res.statusCode);
    }
    final data = body['data'] as Map;
    final user =
        UserModel.fromJson((data['user'] as Map).cast<String, dynamic>());
    final session = AuthSession(
      user: user,
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
    );
    await _storage.saveSession(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      userId: user.id,
      phone: user.phone,
      role: user.role,
    );
    return session;
  }
}
