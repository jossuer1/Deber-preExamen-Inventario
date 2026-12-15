class ProductionMaterial {
  const ProductionMaterial({
    required this.name,
    required this.unit,
    required this.stock,
    required this.quantity,
    required this.tracked,
  });

  final String name;
  final String unit;
  final num stock;
  final num quantity;
  final bool tracked;

  bool get wholeUnits => unit == 'unit' || unit == 'box' || unit == 'roll';

  int capacity(num perPiece) =>
      (stock * 1000).round() ~/ (perPiece * 1000).round();

  num missing(int pieces, num perPiece) {
    final difference =
        pieces * (perPiece * 1000).round() - (stock * 1000).round();
    return difference <= 0 ? 0 : difference / 1000;
  }

  factory ProductionMaterial.fromJson(Map<String, dynamic> json) =>
      ProductionMaterial(
        name: json['name'] as String,
        unit: json['unit'] as String,
        stock: json['stock'] as num,
        quantity: json['quantity'] as num,
        tracked: json['tracked'] as bool,
      );
}

class ProductionIdea {
  const ProductionIdea({required this.name, required this.materials});

  final String name;
  final List<ProductionMaterial> materials;

  factory ProductionIdea.fromJson(Map<String, dynamic> json) => ProductionIdea(
    name: json['name'] as String,
    materials: (json['materials'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(ProductionMaterial.fromJson)
        .toList(),
  );
}
