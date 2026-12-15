import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartstock_ai/models/production_idea.dart';
import 'package:smartstock_ai/features/scanner/screens/product_scanner_dialog.dart';
import 'package:smartstock_ai/services/ai_service.dart';
import 'package:smartstock_ai/services/camera_service.dart';

class _TestCamera implements CameraService {
  @override
  Future<Uint8List?> selectPhoto({required bool useCamera}) async =>
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
      );
}

class _TestAI implements AIService {
  @override
  Future<({List<ProductionIdea> ideas, bool truncated})>
  planProduction() async => (ideas: <ProductionIdea>[], truncated: false);
  int analyses = 0;

  @override
  Future<ProductSuggestion> identifyProduct(Uint8List bytes) async {
    analyses++;
    return const ProductSuggestion(name: 'Taladro de prueba', unit: 'unit');
  }
}

void main() {
  testWidgets('Pide confirmación antes de analizar y devuelve una sugerencia', (
    tester,
  ) async {
    final ai = _TestAI();
    ProductSuggestion? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDialog<ProductSuggestion>(
                  context: context,
                  builder: (_) =>
                      ProductScannerDialog(camera: _TestCamera(), ai: ai),
                );
              },
              child: const Text('Abrir escáner'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir escáner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elegir foto'));
    await tester.pumpAndSettle();
    expect(ai.analyses, 0);
    expect(
      find.textContaining('la foto se enviará al servicio de IA'),
      findsOneWidget,
    );

    await tester.tap(find.text('Analizar foto'));
    await tester.pumpAndSettle();
    expect(ai.analyses, 1);
    expect(result?.name, 'Taladro de prueba');
  });
}
