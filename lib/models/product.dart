enum ProductType {
  rawMaterial('raw_material'),
  commercial('commercial'),
  manufactured('manufactured');

  const ProductType(this.code);

  final String code;
}

class Product {
  const Product({
    required this.id,
    required this.businessId,
    required this.categoryId,
    required this.name,
    this.description,
    required this.productType,
    required this.stock,
    required this.minStock,
    required this.unit,
    required this.averageCost,
    this.salePrice,
    this.barcode,
    this.imagePath,
    required this.attributes,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String businessId;
  final String categoryId;
  final String name;
  final String? description;
  final ProductType productType;
  final num stock;
  final num minStock;
  final String unit;
  final num averageCost;
  final num? salePrice;
  final String? barcode;
  final String? imagePath;
  final Map<String, Object?> attributes;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Product.fromJson(Map<String, Object?> json) => Product(
    id: json['id'] as String,
    businessId: json['business_id'] as String,
    categoryId: json['category_id'] as String,
    name: json['name'] as String,
    description: json['description'] as String?,
    productType: ProductType.values.firstWhere(
      (type) => type.code == json['product_type'],
      orElse: () => throw const FormatException('Invalid product type'),
    ),
    stock: json['stock'] as num,
    minStock: json['min_stock'] as num,
    unit: json['unit'] as String,
    averageCost: json['average_cost'] as num,
    salePrice: json['sale_price'] as num?,
    barcode: json['barcode'] as String?,
    imagePath: json['image_path'] as String?,
    attributes: Map<String, Object?>.unmodifiable(
      json['attributes'] as Map<String, Object?>,
    ),
    isActive: json['is_active'] as bool,
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
  );
}
