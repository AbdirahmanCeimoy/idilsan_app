import 'package:dio/dio.dart';
import 'api_config.dart';
import 'auth_storage.dart';

/// Thin Dio wrapper that:
///   1. Points at the right base URL per platform
///   2. Attaches `Authorization: Bearer <access>` on every request
///   3. On 401, tries to refresh once and retries
///
/// Call sites get back the raw `response.data` (JSON) and should use
/// `ApiEnvelope` to unwrap { success, data, error } consistently.
class ApiClient {
  ApiClient(this.storage) {
    dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      headers: {'Content-Type': 'application/json'},
      // Don't throw on 4xx — we want to inspect the envelope first.
      validateStatus: (code) => code != null && code < 500,
    ));

    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (opts, handler) {
        final token = storage.accessToken;
        if (token != null && token.isNotEmpty) {
          opts.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(opts);
      },
      onError: (err, handler) async {
        final status = err.response?.statusCode;
        final isAuthReq = err.requestOptions.path.contains('/api/auth/');
        if (status == 401 && !isAuthReq && storage.refreshToken != null) {
          try {
            await _refresh();
            final req = err.requestOptions;
            final retried = await dio.fetch(req);
            return handler.resolve(retried);
          } catch (_) {
            await storage.clear();
          }
        }
        handler.next(err);
      },
    ));
  }

  final AuthStorage storage;
  late final Dio dio;

  Future<void> _refresh() async {
    final res = await dio.post(
      '/api/auth/refresh',
      data: {'refreshToken': storage.refreshToken},
    );
    final d = (res.data as Map)['data'] as Map;
    await storage.updateTokens(
      accessToken: d['accessToken'] as String,
      refreshToken: d['refreshToken'] as String,
    );
  }
}

/// Response envelope matching backend ApiResponse.ok/created/noContent.
class ApiEnvelope<T> {
  final bool success;
  final T? data;
  final String? error;
  final Map<String, dynamic>? details;
  final String? message;

  ApiEnvelope({
    required this.success,
    this.data,
    this.error,
    this.details,
    this.message,
  });

  static ApiEnvelope<T> parse<T>(
    Response res,
    T Function(Map<String, dynamic>) fromData,
  ) {
    final body = res.data;
    if (body is! Map) {
      return ApiEnvelope<T>(success: false, error: 'Invalid response');
    }
    final success = body['success'] == true;
    if (!success) {
      return ApiEnvelope<T>(
        success: false,
        error: (body['error'] ?? 'Request failed') as String,
        details: (body['details'] as Map?)?.cast<String, dynamic>(),
      );
    }
    final data = body['data'];
    if (data is Map<String, dynamic>) {
      return ApiEnvelope<T>(
        success: true,
        data: fromData(data),
        message: body['message'] as String?,
      );
    }
    return ApiEnvelope<T>(
      success: true,
      message: body['message'] as String?,
    );
  }
}

/// Wrap any Dio call to surface a clean error message.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, {this.statusCode});
  @override
  String toString() => 'ApiException($statusCode): $message';
}
