class InventoryMovement {
  const InventoryMovement({
    required this.id,
    required this.businessId,
    required this.productId,
    this.productionId,
    required this.operationId,
    required this.movementType,
    required this.quantity,
    required this.unitCost,
    this.unitSalePrice,
    required this.stockBefore,
    required this.stockAfter,
    this.notes,
    required this.createdAt,
  });

  final String id;
  final String businessId;
  final String productId;
  final String? productionId;
  final String operationId;
  final String movementType;
  final num quantity;
  final num unitCost;
  final num? unitSalePrice;
  final num stockBefore;
  final num stockAfter;
  final String? notes;
  final DateTime createdAt;

  factory InventoryMovement.fromJson(Map<String, Object?> json) =>
      InventoryMovement(
        id: json['id'] as String,
        businessId: json['business_id'] as String,
        productId: json['product_id'] as String,
        productionId: json['production_id'] as String?,
        operationId: json['operation_id'] as String,
        movementType: json['movement_type'] as String,
        quantity: json['quantity'] as num,
        unitCost: json['unit_cost'] as num,
        unitSalePrice: json['unit_sale_price'] as num?,
        stockBefore: json['stock_before'] as num,
        stockAfter: json['stock_after'] as num,
        notes: json['notes'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
