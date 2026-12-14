import 'package:flutter_test/flutter_test.dart';
import 'package:smartstock_ai/features/inventory/stock_status.dart';
import 'package:smartstock_ai/models/product.dart';

Product sampleProduct({required num stock, required num minimum}) {
  final date = DateTime.utc(2026, 1, 1);
  return Product(
    id: 'sample-product',
    businessId: 'sample-business',
    categoryId: 'sample-category',
    name: 'Tela de prueba',
    productType: ProductType.rawMaterial,
    stock: stock,
    minStock: minimum,
    unit: 'm',
    averageCost: 0,
    attributes: const {},
    isActive: true,
    createdAt: date,
    updatedAt: date,
  );
}

void main() {
  test('zero stock is out of stock even with a zero minimum', () {
    final product = sampleProduct(stock: 0, minimum: 0);
    expect(product.stockStatus, StockStatus.outOfStock);
    expect(product.minimumRestockQuantity, 0);
  });

  test('stock at the threshold triggers a low-stock alert', () {
    final product = sampleProduct(stock: 5, minimum: 5);
    expect(product.stockStatus, StockStatus.low);
    expect(product.minimumRestockQuantity, 0);
  });

  test('stock below the threshold preserves quantity precision', () {
    final product = sampleProduct(stock: 1.1, minimum: 1.201);
    expect(product.stockStatus, StockStatus.low);
    expect(product.minimumRestockQuantity, 0.101);
  });

  test('stock above the threshold is sufficient', () {
    final product = sampleProduct(stock: 6, minimum: 5);
    expect(product.stockStatus, StockStatus.sufficient);
    expect(product.minimumRestockQuantity, 0);
  });
}
