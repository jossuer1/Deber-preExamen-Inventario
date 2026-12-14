class DashboardSummary {
  const DashboardSummary({
    required this.activeProducts,
    required this.lowStock,
    required this.inventoryValue,
    required this.salesCount,
    required this.salesTotal,
    required this.grossProfit,
  });

  final int activeProducts;
  final int lowStock;
  final num inventoryValue;
  final int salesCount;
  final num salesTotal;
  final num grossProfit;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) =>
      DashboardSummary(
        activeProducts: json['active_products'] as int,
        lowStock: json['low_stock'] as int,
        inventoryValue: json['inventory_value'] as num,
        salesCount: json['sales_count'] as int,
        salesTotal: json['sales_total'] as num,
        grossProfit: json['gross_profit'] as num,
      );
}
