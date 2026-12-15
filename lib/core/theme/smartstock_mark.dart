import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

class SmartStockMark extends StatelessWidget {
  const SmartStockMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _BoxPainter());
}

class _BoxPainter extends CustomPainter {
  const _BoxPainter();

  @override
  void paint(Canvas drawing, Size size) {
    drawing.scale(size.width / 48, size.height / 48);
    final paint = Paint()..isAntiAlias = true;
    drawing.drawPath(
      Path()
        ..moveTo(4, 13)
        ..lineTo(24, 3)
        ..lineTo(44, 13)
        ..lineTo(24, 23)
        ..close(),
      paint..color = brandGreen,
    );
    drawing.drawPath(
      Path()
        ..moveTo(4, 15)
        ..lineTo(23, 25)
        ..lineTo(23, 45)
        ..lineTo(4, 35)
        ..close(),
      paint..color = glacier,
    );
    drawing.drawPath(
      Path()
        ..moveTo(25, 25)
        ..lineTo(44, 15)
        ..lineTo(44, 35)
        ..lineTo(25, 45)
        ..close(),
      paint..color = sage,
    );
  }

  @override
  bool shouldRepaint(_BoxPainter oldDelegate) => false;
}
