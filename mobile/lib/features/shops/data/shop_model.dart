/// Mirrors the shops row returned by the backend.
///
/// Verified = status === 'approved'. The plan field (free | pro | premium)
/// is used to show a plan pill on the profile.
class ShopModel {
  final String id;
  final String ownerId;
  final String name;
  final String slug;
  final String? description;
  final String? logoUrl;
  final String? coverUrl;
  final String phone;
  final String? whatsapp;
  final String? email;
  final String city;
  final String? district;
  final String? street;
  final String status;
  final String plan;
  final double rating;
  final int totalReviews;
  final double totalSales;

  const ShopModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.slug,
    required this.phone,
    required this.city,
    required this.status,
    required this.plan,
    required this.rating,
    required this.totalReviews,
    required this.totalSales,
    this.description,
    this.logoUrl,
    this.coverUrl,
    this.whatsapp,
    this.email,
    this.district,
    this.street,
  });

  bool get isApproved => status == 'approved';

  String get locationLine {
    final parts = <String>[
      if (district != null && district!.isNotEmpty) district!,
      city,
    ];
    return parts.join(', ');
  }

  factory ShopModel.fromJson(Map<String, dynamic> j) {
    double toDbl(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0;
    }

    return ShopModel(
      id: j['id'] as String,
      ownerId: j['owner_id'] as String,
      name: j['name'] as String,
      slug: j['slug'] as String,
      description: j['description'] as String?,
      logoUrl: j['logo_url'] as String?,
      coverUrl: j['cover_url'] as String?,
      phone: j['phone'] as String,
      whatsapp: j['whatsapp'] as String?,
      email: j['email'] as String?,
      city: j['city'] as String,
      district: j['district'] as String?,
      street: j['street'] as String?,
      status: (j['status'] as String?) ?? 'pending',
      plan: (j['plan'] as String?) ?? 'free',
      rating: toDbl(j['rating']),
      totalReviews: (j['total_reviews'] as num?)?.toInt() ?? 0,
      totalSales: toDbl(j['total_sales']),
    );
  }
}
