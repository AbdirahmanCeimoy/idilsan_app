class AddressModel {
  final String id;
  final String label;
  final String city;
  final String? district;
  final String? street;
  final String? landmark;
  final double? latitude;
  final double? longitude;
  final bool isDefault;

  const AddressModel({
    required this.id,
    required this.label,
    required this.city,
    required this.isDefault,
    this.district,
    this.street,
    this.landmark,
    this.latitude,
    this.longitude,
  });

  factory AddressModel.fromJson(Map<String, dynamic> j) {
    double? toDblOrNull(dynamic v) => v == null
        ? null
        : (v is num ? v.toDouble() : double.tryParse(v.toString()));
    return AddressModel(
      id: j['id'] as String,
      label: j['label'] as String,
      city: j['city'] as String,
      district: j['district'] as String?,
      street: j['street'] as String?,
      landmark: j['landmark'] as String?,
      latitude: toDblOrNull(j['latitude']),
      longitude: toDblOrNull(j['longitude']),
      isDefault: j['is_default'] == true,
    );
  }

  String get oneLine {
    final parts = <String>[
      if (street?.isNotEmpty == true) street!,
      if (district?.isNotEmpty == true) district!,
      city,
    ];
    return parts.join(', ');
  }
}
