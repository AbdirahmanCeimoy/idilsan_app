import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';

/// Thin wrapper over POST /api/uploads and /api/uploads/batch.
/// Uses dio's MultipartFile — works on web (bytes) and mobile (path).
class UploadRepository {
  UploadRepository(this._api);
  final ApiClient _api;

  /// Upload a single image. Pass either `path` (mobile) or `bytes`+`filename`
  /// (web). Returns the public URL the backend serves it at.
  Future<String> uploadOne({
    String? path,
    List<int>? bytes,
    String filename = 'image.jpg',
  }) async {
    final file = _multipart(path: path, bytes: bytes, filename: filename);
    final form = FormData.fromMap({'image': file});
    final res = await _api.dio.post('/api/uploads', data: form);
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Upload failed',
          statusCode: res.statusCode);
    }
    return (body['data'] as Map)['url'] as String;
  }

  /// Upload up to 8 images in one request. Each item is either a path
  /// or a `(bytes, filename)` pair. Returns URLs in the same order.
  Future<List<String>> uploadBatch(List<_UploadItem> items) async {
    if (items.isEmpty) return const [];
    final files = items
        .map((it) => _multipart(
              path: it.path,
              bytes: it.bytes,
              filename: it.filename,
            ))
        .toList();
    final form = FormData.fromMap({'images': files});
    final res = await _api.dio.post('/api/uploads/batch', data: form);
    final body = res.data as Map;
    if (body['success'] != true) {
      throw ApiException(body['error']?.toString() ?? 'Upload failed',
          statusCode: res.statusCode);
    }
    return ((body['data'] as Map)['urls'] as List).cast<String>();
  }

  MultipartFile _multipart({
    String? path,
    List<int>? bytes,
    required String filename,
  }) {
    if (bytes != null) {
      return MultipartFile.fromBytes(bytes, filename: filename);
    }
    if (path != null) {
      return MultipartFile.fromFileSync(path, filename: filename);
    }
    throw ArgumentError('Pass either path or bytes');
  }
}

class _UploadItem {
  final String? path;
  final List<int>? bytes;
  final String filename;
  const _UploadItem({this.path, this.bytes, required this.filename});
}

// Public helpers so callers don't need the private class.
extension UploadBatchHelpers on UploadRepository {
  /// Upload a list of local file paths (mobile only).
  Future<List<String>> uploadPaths(List<String> paths) =>
      uploadBatch(paths
          .map((p) => _UploadItem(
                path: p,
                filename: p.split(RegExp(r'[\\/]')).last,
              ))
          .toList());
}
