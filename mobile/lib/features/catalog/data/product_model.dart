class ProductModel {
  final String id;
  final String shopId;
  final String categoryId;
  final String name;
  final String slug;
  final String? description;
  final List<String> images;
  final double price;
  final double? originalPrice;
  final String unit;
  final int stock;
  final int minOrder;
  final String condition; // new | used | refurbished
  final List<String> tags;
  final double rating;
  final int totalReviews;

  const ProductModel({
    required this.id,
    required this.shopId,
    required this.categoryId,
    required this.name,
    required this.slug,
    required this.images,
    required this.price,
    required this.unit,
    required this.stock,
    required this.minOrder,
    required this.condition,
    required this.tags,
    required this.rating,
    required this.totalReviews,
    this.description,
    this.originalPrice,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    double toDbl(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0;
    }

    return ProductModel(
      id: json['id'] as String,
      shopId: json['shop_id'] as String,
      categoryId: json['category_id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      description: json['description'] as String?,
      images: (json['images'] as List? ?? const []).cast<String>(),
      price: toDbl(json['price']),
      originalPrice:
          json['original_price'] == null ? null : toDbl(json['original_price']),
      unit: json['unit'] as String,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      minOrder: (json['min_order'] as num?)?.toInt() ?? 1,
      condition: (json['condition'] as String?) ?? 'new',
      tags: (json['tags'] as List? ?? const []).cast<String>(),
      rating: toDbl(json['rating']),
      totalReviews: (json['total_reviews'] as num?)?.toInt() ?? 0,
    );
  }
}
