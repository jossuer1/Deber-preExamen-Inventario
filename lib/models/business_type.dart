class BusinessType {
  const BusinessType({
    required this.id,
    required this.name,
    required this.description,
    required this.defaultCategories,
    required this.attributeSchema,
    required this.productionEnabled,
  });

  final String id;
  final String name;
  final String description;
  final List<String> defaultCategories;
  final List<Map<String, Object?>> attributeSchema;
  final bool productionEnabled;

  factory BusinessType.fromJson(Map<String, Object?> json) => BusinessType(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String,
    defaultCategories: List<String>.unmodifiable(
      json['default_categories'] as List,
    ),
    attributeSchema: List.unmodifiable(
      (json['attribute_schema'] as List).map(
        (item) =>
            Map<String, Object?>.unmodifiable(item as Map<String, Object?>),
      ),
    ),
    productionEnabled: json['production_enabled'] as bool,
  );
}
