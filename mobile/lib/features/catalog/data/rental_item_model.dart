class RentalItemModel {
  final String id;
  final String shopId;
  final String categoryId;
  final String name;
  final String? description;
  final List<String> images;
  final double dailyRate;
  final double? weeklyRate;
  final double? monthlyRate;
  final double deposit;
  final bool requiresOperator;
  final double? operatorFeePerDay;
  final int quantity;
  final String condition;
  final List<String> tags;
  final bool deliveryAvailable;
  final double? deliveryFee;
  final double lateFeePerHour;
  final int gracePeriodMinutes;
  final double rating;

  const RentalItemModel({
    required this.id,
    required this.shopId,
    required this.categoryId,
    required this.name,
    required this.images,
    required this.dailyRate,
    required this.deposit,
    required this.requiresOperator,
    required this.quantity,
    required this.condition,
    required this.tags,
    required this.deliveryAvailable,
    required this.lateFeePerHour,
    required this.gracePeriodMinutes,
    required this.rating,
    this.description,
    this.weeklyRate,
    this.monthlyRate,
    this.operatorFeePerDay,
    this.deliveryFee,
  });

  factory RentalItemModel.fromJson(Map<String, dynamic> json) {
    double toDbl(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0;
    }

    double? toDblOrNull(dynamic v) => v == null ? null : toDbl(v);

    return RentalItemModel(
      id: json['id'] as String,
      shopId: json['shop_id'] as String,
      categoryId: json['category_id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      images: (json['images'] as List? ?? const []).cast<String>(),
      dailyRate: toDbl(json['daily_rate']),
      weeklyRate: toDblOrNull(json['weekly_rate']),
      monthlyRate: toDblOrNull(json['monthly_rate']),
      deposit: toDbl(json['deposit']),
      requiresOperator: json['requires_operator'] == true,
      operatorFeePerDay: toDblOrNull(json['operator_fee_per_day']),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      condition: (json['condition'] as String?) ?? 'good',
      tags: (json['tags'] as List? ?? const []).cast<String>(),
      deliveryAvailable: json['delivery_available'] == true,
      deliveryFee: toDblOrNull(json['delivery_fee']),
      lateFeePerHour: toDbl(json['late_fee_per_hour']),
      gracePeriodMinutes:
          (json['grace_period_minutes'] as num?)?.toInt() ?? 60,
      rating: toDbl(json['rating']),
    );
  }
}
