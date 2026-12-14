class Production {
  const Production({
    required this.id,
    required this.businessId,
    required this.recipeId,
    required this.productId,
    required this.operationId,
    required this.quantityProduced,
    required this.materialCost,
    required this.laborCost,
    required this.additionalCost,
    required this.totalCost,
    required this.unitCost,
    required this.createdAt,
  });

  final String id;
  final String businessId;
  final String recipeId;
  final String productId;
  final String operationId;
  final num quantityProduced;
  final num materialCost;
  final num laborCost;
  final num additionalCost;
  final num totalCost;
  final num unitCost;
  final DateTime createdAt;

  factory Production.fromJson(Map<String, Object?> json) => Production(
    id: json['id'] as String,
    businessId: json['business_id'] as String,
    recipeId: json['recipe_id'] as String,
    productId: json['product_id'] as String,
    operationId: json['operation_id'] as String,
    quantityProduced: json['quantity_produced'] as num,
    materialCost: json['material_cost'] as num,
    laborCost: json['labor_cost'] as num,
    additionalCost: json['additional_cost'] as num,
    totalCost: json['total_cost'] as num,
    unitCost: json['unit_cost'] as num,
    createdAt: DateTime.parse(json['created_at'] as String),
  );
}
