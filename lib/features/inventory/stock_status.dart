import '../../models/product.dart';

enum StockStatus { outOfStock, low, sufficient }

extension ProductStockStatus on Product {
  StockStatus get stockStatus {
    if (stock == 0) return StockStatus.outOfStock;
    if (stock <= minStock) return StockStatus.low;
    return StockStatus.sufficient;
  }

  num get minimumRestockQuantity {
    if (stock >= minStock) return 0;

    // Inventory quantities are stored with up to three decimal places.
    final shortage = (minStock * 1000).round() - (stock * 1000).round();
    return shortage / 1000;
  }
}
