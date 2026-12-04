/// Mirrors the reviews row returned by the backend.
class ReviewModel {
  final String id;
  final String userId;
  final String shopId;
  final String? orderId;
  final String? rentalId;
  final String? productId;
  final String? rentalItemId;
  final int rating;
  final String? title;
  final String? comment;
  final List<String> images;
  final bool isVerified;
  final int helpfulCount;
  final String? shopReply;
  final DateTime? shopReplyAt;
  final DateTime createdAt;

  const ReviewModel({
    required this.id,
    required this.userId,
    required this.shopId,
    required this.rating,
    required this.images,
    required this.isVerified,
    required this.helpfulCount,
    required this.createdAt,
    this.orderId,
    this.rentalId,
    this.productId,
    this.rentalItemId,
    this.title,
    this.comment,
    this.shopReply,
    this.shopReplyAt,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> j) => ReviewModel(
        id: j['id'] as String,
        userId: j['user_id'] as String,
        shopId: j['shop_id'] as String,
        orderId: j['order_id'] as String?,
        rentalId: j['rental_id'] as String?,
        productId: j['product_id'] as String?,
        rentalItemId: j['rental_item_id'] as String?,
        rating: (j['rating'] as num?)?.toInt() ?? 0,
        title: j['title'] as String?,
        comment: j['comment'] as String?,
        images: (j['images'] as List? ?? const []).cast<String>(),
        isVerified: j['is_verified'] as bool? ?? false,
        helpfulCount: (j['helpful_count'] as num?)?.toInt() ?? 0,
        shopReply: j['shop_reply'] as String?,
        shopReplyAt: j['shop_reply_at'] != null
            ? DateTime.tryParse(j['shop_reply_at'] as String)
            : null,
        createdAt:
            DateTime.tryParse(j['created_at'] as String? ?? '') ??
                DateTime.now(),
      );
}
