import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:smartstock_ai/features/onboarding/business_viewmodel.dart';
import 'package:smartstock_ai/features/onboarding/screens/business_setup.dart';
import 'package:smartstock_ai/models/business.dart';
import 'package:smartstock_ai/models/business_type.dart';
import 'package:smartstock_ai/services/business_service.dart';

const _ownerId = 'test-owner';
const _type = BusinessType(
  id: 'food',
  name: 'Restaurante',
  description: 'Inventario de ingredientes.',
  defaultCategories: ['Ingredientes', 'Bebidas'],
  attributeSchema: [],
  productionEnabled: true,
);

class _TestBusinessService implements BusinessService {
  Business? business;
  bool failLoad = false;
  bool failSave = false;
  int catalogRequests = 0;

  @override
  Future<Business?> getBusiness(String ownerId) async {
    expect(ownerId, _ownerId);
    if (failLoad) throw const FormatException('Test load error');
    return business;
  }

  @override
  Future<List<BusinessType>> getBusinessTypes() async {
    catalogRequests++;
    return [_type];
  }

  @override
  Future<void> createBusiness({
    required String businessTypeId,
    required String name,
    String? city,
  }) async {
    if (failSave) throw const FormatException('Test save error');
    business = Business(
      id: 'test-business',
      ownerId: _ownerId,
      businessTypeId: businessTypeId,
      name: name,
      currency: 'USD',
      city: city,
      createdAt: DateTime.utc(2026, 12, 13),
    );
  }
}

Future<void> _showSetup(
  WidgetTester tester,
  _TestBusinessService service,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ChangeNotifierProvider(
          create: (_) => BusinessViewModel(service, _ownerId)..load(),
          child: const BusinessSetup(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Distingue una consulta fallida de un negocio por crear', (
    tester,
  ) async {
    final service = _TestBusinessService()..failLoad = true;
    await _showSetup(tester, service);

    expect(find.text('Crear negocio'), findsNothing);
    expect(service.catalogRequests, 0);
    service.failLoad = false;
    await tester.tap(find.text('Volver a intentar'));
    await tester.pumpAndSettle();
    expect(find.text('Configura tu negocio'), findsOneWidget);
  });

  testWidgets('Conserva el formulario y recupera el negocio creado', (
    tester,
  ) async {
    final service = _TestBusinessService()..failSave = true;
    await _showSetup(tester, service);

    await tester.tap(find.text('Modalidad'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restaurante').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Categorías iniciales: Ingredientes, Bebidas'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byType(TextFormField).first,
      ' Café de prueba ',
    );
    await tester.tap(find.text('Crear negocio'));
    await tester.pumpAndSettle();
    expect(
      find.text('No se pudo guardar el negocio. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    expect(find.text(' Café de prueba '), findsOneWidget);

    service.failSave = false;
    await tester.tap(find.text('Crear negocio'));
    await tester.pumpAndSettle();
    expect(find.text('Café de prueba'), findsOneWidget);
    expect(find.text('Crear negocio'), findsNothing);
    expect(service.business?.businessTypeId, 'food');
    expect(service.catalogRequests, 1);

    await tester.pumpWidget(const SizedBox());
    await _showSetup(tester, service);
    expect(find.text('Café de prueba'), findsOneWidget);
    expect(find.text('Crear negocio'), findsNothing);
    expect(service.catalogRequests, 1);
  });
}
