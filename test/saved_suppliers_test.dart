import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartstock_ai/features/suppliers/screens/saved_suppliers.dart';
import 'package:smartstock_ai/models/business.dart';
import 'package:smartstock_ai/services/location_service.dart';
import 'package:smartstock_ai/services/supplier_service.dart';

class _SupplierStore implements SupplierService {
  Supplier? saved;

  @override
  Future<List<Supplier>> list(String businessId) async => [?saved];

  @override
  Future<void> save({
    required String businessId,
    String? supplierId,
    required String name,
    String? address,
    String? city,
    double? latitude,
    double? longitude,
  }) async {
    expect(businessId, 'business-test');
    saved = Supplier(
      id: 'supplier-test',
      name: name,
      address: address,
      city: city,
      latitude: latitude,
      longitude: longitude,
    );
  }
}

class _Position extends LocationService {
  @override
  Future<Position> getCurrentLocation() async => Position(
    latitude: -0.2,
    longitude: -78.5,
    timestamp: DateTime.utc(2026),
    accuracy: 12,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

void main() {
  testWidgets('Guarda un proveedor por GPS sin escribir dirección', (
    tester,
  ) async {
    final service = _SupplierStore();
    final location = _Position();
    Uri? map;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SavedSuppliers(
            business: Business(
              id: 'business-test',
              ownerId: 'owner-test',
              businessTypeId: 'textil',
              name: 'Negocio ficticio',
              currency: 'USD',
              createdAt: DateTime.utc(2026),
            ),
            service: service,
            location: location,
            openAddress: (supplier) => map = location.coordinatesOnMap(
              supplier.latitude!,
              supplier.longitude!,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agregar proveedor'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Proveedor de tela',
    );
    await tester.tap(find.text('Usar mi ubicación actual'));
    await tester.pumpAndSettle();
    expect(find.text('Ubicación capturada'), findsOneWidget);
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(service.saved?.address, isNull);
    expect(find.text('Punto GPS guardado'), findsOneWidget);
    await tester.tap(find.text('Proveedor de tela'));
    expect(map?.queryParameters['query'], '-0.2,-78.5');
  });
}
