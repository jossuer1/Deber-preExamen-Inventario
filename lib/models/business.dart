class Business {
  const Business({
    required this.id,
    required this.ownerId,
    required this.businessTypeId,
    required this.name,
    required this.currency,
    this.city,
    required this.createdAt,
  });

  final String id;
  final String ownerId;
  final String businessTypeId;
  final String name;
  final String currency;
  final String? city;
  final DateTime createdAt;

  factory Business.fromJson(Map<String, Object?> json) => Business(
    id: json['id'] as String,
    ownerId: json['owner_id'] as String,
    businessTypeId: json['business_type_id'] as String,
    name: json['name'] as String,
    currency: json['currency'] as String,
    city: json['city'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
  );
}
