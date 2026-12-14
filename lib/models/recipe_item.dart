class RecipeItem {
  const RecipeItem({
    required this.id,
    required this.businessId,
    required this.recipeId,
    required this.materialId,
    required this.quantity,
  });

  final String id;
  final String businessId;
  final String recipeId;
  final String materialId;
  final num quantity;

  factory RecipeItem.fromJson(Map<String, Object?> json) => RecipeItem(
    id: json['id'] as String,
    businessId: json['business_id'] as String,
    recipeId: json['recipe_id'] as String,
    materialId: json['material_id'] as String,
    quantity: json['quantity'] as num,
  );
}
