enum RecipeSource { manual, ai }

class Recipe {
  const Recipe({
    required this.id,
    required this.businessId,
    required this.productId,
    required this.name,
    required this.yieldQuantity,
    required this.source,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String businessId;
  final String productId;
  final String name;
  final num yieldQuantity;
  final RecipeSource source;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Recipe.fromJson(Map<String, Object?> json) => Recipe(
    id: json['id'] as String,
    businessId: json['business_id'] as String,
    productId: json['product_id'] as String,
    name: json['name'] as String,
    yieldQuantity: json['yield_quantity'] as num,
    source: RecipeSource.values.byName(json['source'] as String),
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
  );
}
