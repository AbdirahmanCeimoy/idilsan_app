import '../../../core/api/api_client.dart';
import 'review_model.dart';

class ReviewRepository {
  ReviewRepository(this._api);
  final ApiClient _api;

  Future<List<ReviewModel>> list({
    String? productId,
    String? rentalItemId,
    String? shopId,
    int? minRating,
    int page = 1,
    int limit = 30,
  }) async {
    final res = await _api.dio.get('/api/reviews', queryParameters: {
      'page': page,
      'limit': limit,
      if (productId != null) 'productId': productId,
      if (rentalItemId != null) 'rentalItemId': rentalItemId,
      if (shopId != null) 'shopId': shopId,
      if (minRating != null) 'minRating': minRating,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load reviews');
    }
    final data = body['data'] as Map;
    final rows = (data['reviews'] as List? ?? const []);
    return rows
        .map((e) => ReviewModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ReviewModel>> listMine({int page = 1, int limit = 30}) async {
    final res = await _api.dio.get('/api/reviews/mine', queryParameters: {
      'page': page,
      'limit': limit,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load my reviews');
    }
    final data = body['data'] as Map;
    final rows = (data['reviews'] as List? ?? const []);
    return rows
        .map((e) => ReviewModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ReviewModel> createProductReview({
    required String orderId,
    required String productId,
    required int rating,
    String? title,
    String? comment,
  }) async {
    final res = await _api.dio.post('/api/reviews/products', data: {
      'orderId': orderId,
      'productId': productId,
      'rating': rating,
      if (title != null && title.isNotEmpty) 'title': title,
      if (comment != null && comment.isNotEmpty) 'comment': comment,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to submit review');
    }
    final data = body['data'] as Map;
    return ReviewModel.fromJson(data['review'] as Map<String, dynamic>);
  }

  Future<ReviewModel> createRentalReview({
    required String rentalId,
    required int rating,
    String? title,
    String? comment,
  }) async {
    final res = await _api.dio.post('/api/reviews/rentals', data: {
      'rentalId': rentalId,
      'rating': rating,
      if (title != null && title.isNotEmpty) 'title': title,
      if (comment != null && comment.isNotEmpty) 'comment': comment,
    });
    final body = res.data as Map;
    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to submit review');
    }
    final data = body['data'] as Map;
    return ReviewModel.fromJson(data['review'] as Map<String, dynamic>);
  }

  Future<void> markHelpful(String id) async {
    await _api.dio.post('/api/reviews/$id/helpful');
  }
}
