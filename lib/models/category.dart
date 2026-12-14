class Category {
  const Category({
    required this.id,
    required this.businessId,
    required this.name,
    required this.createdAt,
  });

  final String id;
  final String businessId;
  final String name;
  final DateTime createdAt;

  factory Category.fromJson(Map<String, Object?> json) => Category(
    id: json['id'] as String,
    businessId: json['business_id'] as String,
    name: json['name'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
  );
}
