import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/category.dart';
import '../models/dashboard_summary.dart';
import '../models/inventory_movement.dart';
import '../models/product.dart';

typedef RecentMovement = ({InventoryMovement movement, String productName});

class InventoryService {
  const InventoryService(this._client);

  final SupabaseClient _client;
  static const historyLimit = 50;

  Future<List<RecentMovement>> getRecentMovements(String businessId) async {
    final rows = await _client
        .from('inventory_movements')
        .select('*,products(name)')
        .eq('business_id', businessId)
        .order('created_at', ascending: false)
        .order('id')
        .limit(4);
    return rows
        .map(
          (row) => (
            movement: InventoryMovement.fromJson(row),
            productName:
                (row['products'] as Map<String, dynamic>?)?['name']
                    as String? ??
                'Producto',
          ),
        )
        .toList();
  }

  Future<DashboardSummary> getDashboardSummary(String businessId) async {
    final data = await _client.rpc<Map<String, dynamic>?>(
      'get_dashboard_summary',
      params: {'p_business_id': businessId},
    );
    if (data == null) throw StateError('Resumen del negocio no disponible');
    return DashboardSummary.fromJson(data);
  }

  Future<List<Category>> getCategories(String businessId) => _fetchPages(
    (start, end) => _client
        .from('categories')
        .select()
        .eq('business_id', businessId)
        .order('name')
        .order('id')
        .range(start, end),
    Category.fromJson,
  );

  Future<List<Product>> getProducts(String businessId) => _fetchPages(
    (start, end) => _client
        .from('products')
        .select()
        .eq('business_id', businessId)
        .eq('is_active', true)
        .order('name')
        .order('id')
        .range(start, end),
    Product.fromJson,
  );

  Future<List<InventoryMovement>> getMovements(
    String businessId,
    String productId,
  ) async {
    final rows = await _client
        .from('inventory_movements')
        .select()
        .eq('business_id', businessId)
        .eq('product_id', productId)
        .order('created_at', ascending: false)
        .order('id')
        .limit(historyLimit);
    return rows.map(InventoryMovement.fromJson).toList(growable: false);
  }

  Future<void> createProduct({
    required String operationId,
    required String categoryId,
    required String name,
    required ProductType type,
    required String unit,
    required num minStock,
    required num initialStock,
    required num initialCost,
    num? salePrice,
  }) async {
    await _client.rpc<String>(
      'create_product',
      params: {
        'p_operation_id': operationId,
        'p_category_id': categoryId,
        'p_name': name,
        'p_product_type': type.code,
        'p_unit': unit,
        'p_min_stock': minStock,
        'p_initial_stock': initialStock,
        'p_initial_cost': initialCost,
        'p_sale_price': salePrice,
      },
    );
  }

  Future<void> registerMovement({
    required String operationId,
    required String productId,
    required bool isSale,
    required num quantity,
    required num price,
    String? notes,
  }) async {
    await _client.rpc<String>(
      isSale ? 'register_sale' : 'register_purchase',
      params: {
        'p_operation_id': operationId,
        'p_product_id': productId,
        'p_quantity': quantity,
        if (isSale) 'p_unit_sale_price': price else 'p_unit_cost': price,
        'p_notes': notes,
      },
    );
  }

  Future<List<T>> _fetchPages<T>(
    Future<List<Map<String, dynamic>>> Function(int start, int end) fetch,
    T Function(Map<String, Object?>) decode,
  ) async {
    const pageSize = 100;
    final items = <T>[];
    for (var start = 0; ; start += pageSize) {
      final page = await fetch(start, start + pageSize - 1);
      items.addAll(page.map(decode));
      if (page.length < pageSize) return items;
    }
  }
}
