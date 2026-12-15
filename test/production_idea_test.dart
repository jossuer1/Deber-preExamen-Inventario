import 'package:flutter_test/flutter_test.dart';
import 'package:smartstock_ai/models/production_idea.dart';

void main() {
  test('Calcula piezas enteras y faltantes con unidades decimales', () {
    const fabric = ProductionMaterial(
      name: 'Tela',
      unit: 'm',
      stock: 4.2,
      quantity: 1.4,
      tracked: true,
    );
    expect(fabric.capacity(1.4), 3);
    expect(fabric.missing(4, 1.4), 1.4);
    expect(fabric.missing(3, 1.4), 0);
    expect(fabric.capacity(1.6), 2);
  });
}
