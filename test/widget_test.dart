import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartstock_ai/app.dart';

void main() {
  testWidgets('Muestra la pantalla inicial de SmartStock AI', (tester) async {
    await tester.pumpWidget(const SmartStockApp());

    expect(find.text('SmartStock AI'), findsOneWidget);
    expect(find.text('Tu negocio, bajo control'), findsOneWidget);
    expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
  });
}
