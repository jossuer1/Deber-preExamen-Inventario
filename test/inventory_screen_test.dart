import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:smartstock_ai/core/theme/app_theme.dart';
import 'package:smartstock_ai/features/auth/auth_viewmodel.dart';
import 'package:smartstock_ai/features/dashboard/screens/business_dashboard.dart';
import 'package:smartstock_ai/features/inventory/screens/inventory_screen.dart';
import 'package:smartstock_ai/features/suppliers/screens/suppliers_screen.dart';
import 'package:smartstock_ai/features/workspace/business_workspace.dart';
import 'package:smartstock_ai/models/business.dart';
import 'package:smartstock_ai/models/category.dart';
import 'package:smartstock_ai/models/dashboard_summary.dart';
import 'package:smartstock_ai/models/inventory_movement.dart';
import 'package:smartstock_ai/models/product.dart';
import 'package:smartstock_ai/models/production_idea.dart';
import 'package:smartstock_ai/services/ai_service.dart';
import 'package:smartstock_ai/services/auth_service.dart';
import 'package:smartstock_ai/services/inventory_service.dart';
import 'package:smartstock_ai/services/location_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _date = DateTime.utc(2026, 12, 13);
final _business = Business(
  id: 'sample-business',
  ownerId: 'sample-owner',
  businessTypeId: 'tech',
  name: 'Comercio ficticio',
  currency: 'USD',
  createdAt: _date,
);
final _category = Category(
  id: 'sample-category',
  businessId: _business.id,
  name: 'Accesorios',
  createdAt: _date,
);

class _SignedIn implements AuthService {
  @override
  User get currentUser => User(
    id: _business.ownerId,
    appMetadata: const {},
    userMetadata: const {},
    aud: 'authenticated',
    createdAt: _date.toIso8601String(),
  );

  @override
  Stream<User?> get userChanges => const Stream.empty();

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<bool> signUp(String email, String password) async => false;

  @override
  Future<void> signOut() async {}
}

class _Inventory implements InventoryService {
  @override
  Future<List<RecentMovement>> getRecentMovements(String businessId) async =>
      [];
  Product? product;
  final movements = <InventoryMovement>[];
  int summaryRequests = 0;

  @override
  Future<DashboardSummary> getDashboardSummary(String businessId) async {
    expect(businessId, _business.id);
    summaryRequests++;
    return DashboardSummary(
      activeProducts: summaryRequests,
      lowStock: 0,
      inventoryValue: summaryRequests * 25,
      salesCount: 0,
      salesTotal: 0,
      grossProfit: 0,
    );
  }

  @override
  Future<List<Category>> getCategories(String businessId) async => [_category];

  @override
  Future<List<Product>> getProducts(String businessId) async => [?product];

  @override
  Future<List<InventoryMovement>> getMovements(
    String businessId,
    String productId,
  ) async => movements;

  @override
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
    product = Product(
      id: 'sample-product',
      businessId: _business.id,
      categoryId: categoryId,
      name: name,
      productType: type,
      stock: initialStock,
      minStock: minStock,
      unit: unit,
      averageCost: initialCost,
      salePrice: salePrice,
      attributes: const {},
      isActive: true,
      createdAt: _date,
      updatedAt: _date,
    );
  }

  @override
  Future<void> registerMovement({
    required String operationId,
    required String productId,
    required bool isSale,
    required num quantity,
    required num price,
    String? notes,
  }) async {
    final current = product!;
    if (quantity > current.stock) {
      throw const PostgrestException(
        message: 'Stock insuficiente',
        code: 'P0001',
      );
    }
    expect(isSale, isTrue);
    final after = current.stock - quantity;
    movements.add(
      InventoryMovement(
        id: 'sample-movement',
        businessId: _business.id,
        productId: productId,
        operationId: operationId,
        movementType: 'sale',
        quantity: quantity,
        unitCost: current.averageCost,
        unitSalePrice: price,
        stockBefore: current.stock,
        stockAfter: after,
        createdAt: _date,
      ),
    );
    await createProduct(
      operationId: operationId,
      categoryId: current.categoryId,
      name: current.name,
      type: current.productType,
      unit: current.unit,
      minStock: current.minStock,
      initialStock: after,
      initialCost: current.averageCost,
      salePrice: current.salePrice,
    );
  }
}

class _UnavailableLocation extends LocationService {
  Uri? opened;

  @override
  Future<Position> getCurrentLocation() async =>
      throw const FormatException('Activa la ubicación del dispositivo.');

  @override
  Future<bool> openMaps(Uri uri) async {
    opened = uri;
    return true;
  }
}

class _WorkspaceAI implements AIService {
  @override
  Future<ProductSuggestion> identifyProduct(Uint8List bytes) async =>
      const ProductSuggestion();

  @override
  Future<({List<ProductionIdea> ideas, bool truncated})>
  planProduction() async => (ideas: <ProductionIdea>[], truncated: false);
}

void main() {
  testWidgets(
    'Mantiene las cinco secciones y conserva el catálogo entre pestañas',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final service = _Inventory();
      await service.createProduct(
        operationId: 'op',
        categoryId: _category.id,
        name: 'Monitor ficticio',
        type: ProductType.commercial,
        unit: 'unit',
        minStock: 1,
        initialStock: 2,
        initialCost: 20,
      );
      await tester.pumpWidget(
        MaterialApp(
        theme: appTheme,
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => AuthViewModel(_SignedIn())),
              Provider<AIService?>.value(value: _WorkspaceAI()),
            ],
            child: BusinessWorkspace(business: _business, service: service),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final tabs = find.byType(NavigationDestination);
      expect(tabs, findsNWidgets(5));
      expect(find.text('VALOR DEL INVENTARIO'), findsOneWidget);

      await tester.tap(tabs.at(1));
      await tester.pumpAndSettle();
      expect(find.byType(SliverGrid), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'Monitor');
      await tester.tap(tabs.at(2));
      await tester.pumpAndSettle();
      expect(find.text('De materiales a posibilidades.'), findsOneWidget);
      await tester.tap(tabs.at(3));
      await tester.pumpAndSettle();
      expect(find.text('Buscar proveedores'), findsOneWidget);
      await tester.tap(tabs.at(4));
      await tester.pumpAndSettle();
      expect(find.text('Cerrar sesión'), findsOneWidget);
      await tester.tap(tabs.at(1));
      await tester.pumpAndSettle();
      expect(find.text('Monitor'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Permite buscar por ciudad cuando falla la ubicación', (
    tester,
  ) async {
    final location = _UnavailableLocation();
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider(
          create: (_) => AuthViewModel(_SignedIn()),
          child: SuppliersScreen(
            business: _business,
            inventory: _Inventory(),
            location: location,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obtener mi ubicación'));
    await tester.pumpAndSettle();
    expect(find.text('Activa la ubicación del dispositivo.'), findsOneWidget);

    await tester.tap(find.text('Buscar proveedores'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'tela & hilo');
    await tester.enterText(fields.at(1), 'Cuenca');
    await tester.tap(find.text('Buscar en Google Maps'));
    await tester.pumpAndSettle();
    expect(location.opened?.host, 'www.google.com');
    expect(location.opened?.queryParameters, {
      'api': '1',
      'query': 'proveedores de tela & hilo Cuenca',
    });
  });

  testWidgets('Actualiza el resumen al volver del inventario', (tester) async {
    final service = _Inventory();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BusinessDashboard(
            business: _business,
            service: service,
            openInventory: () async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('USD 25.00'), findsOneWidget);

    await tester.tap(find.text('Abrir inventario'));
    await tester.pumpAndSettle();
    expect(find.text('USD 50.00'), findsOneWidget);
    expect(service.summaryRequests, 2);
  });

  testWidgets('Crea un producto, corrige una venta y muestra el historial', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final service = _Inventory();
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider(
          create: (_) => AuthViewModel(_SignedIn()),
          child: InventoryScreen(business: _business, service: service),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Todavía no tienes productos registrados.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Nuevo producto'));
    await tester.pumpAndSettle();
    final dialogFields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(dialogFields.at(0), 'Teclado ficticio');
    await tester.tap(find.text('Categoría'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accesorios').last);
    await tester.pumpAndSettle();
    await tester.enterText(dialogFields.at(1), '2');
    await tester.enterText(dialogFields.at(2), '5');
    await tester.enterText(dialogFields.at(3), '10,25');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final search = find.byType(TextFormField);
    await tester.enterText(search, 'sin coincidencias');
    await tester.pumpAndSettle();
    expect(
      find.text('No hay productos que coincidan con la búsqueda.'),
      findsOneWidget,
    );
    await tester.enterText(search, 'Teclado');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Vista de lista'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teclado ficticio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar venta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '6');
    await tester.enterText(find.byType(TextFormField).at(1), '15');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Stock insuficiente para registrar la venta.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextFormField).at(0), '3');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('2 unit · Stock bajo'), findsOneWidget);
    expect(find.text('Venta · 3'), findsOneWidget);
  });
}
