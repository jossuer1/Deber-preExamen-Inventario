import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'business_experience.dart';

class BusinessArt extends StatelessWidget {
  const BusinessArt({super.key, required this.type, this.variant = ''});

  final String type;
  final String variant;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      painter: _BusinessArtPainter(type, variant),
      child: const SizedBox.expand(),
    ),
  );
}

class _BusinessArtPainter extends CustomPainter {
  const _BusinessArtPainter(this.type, this.variant);
  final String type;
  final String variant;

  @override
  void paint(Canvas drawing, Size size) {
    if (size.isEmpty) return;
    final area = Offset.zero & size;
    final accent = BusinessExperience.forType(type).accent;
    final fill = Paint()..isAntiAlias = true;
    drawing.drawRect(
      area,
      fill
        ..shader = LinearGradient(
          colors: [elevatedSurface, canvas, accent.withValues(alpha: .42)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(area),
    );
    fill.shader = null;
    drawing.save();
    drawing.clipRect(area);
    final scale = math.min(size.width, size.height) / 112;
    drawing.translate(size.width / 2, size.height / 2);
    drawing.scale(scale);
    drawing.drawCircle(
      const Offset(8, -8),
      44,
      fill..color = accent.withValues(alpha: .10),
    );
    drawing.drawOval(
      const Rect.fromLTWH(-51, 29, 102, 12),
      fill..color = canvas.withValues(alpha: .65),
    );
    void block(
      double x,
      double y,
      double w,
      double h,
      Color color, [
      double radius = 7,
    ]) {
      drawing.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(radius),
        ),
        fill..color = color,
      );
    }

    switch (type) {
      case 'textil':
        for (final (x, height, color) in [
          (-37.0, 43.0, glacier),
          (-10.0, 63.0, accent),
          (19.0, 50.0, sage),
        ]) {
          block(x, 27 - height, 23, height, color.withValues(alpha: .84));
          for (var y = 32 - height; y < 25; y += 5) {
            block(x + 1, y, 21, 1.5, canvas.withValues(alpha: .32), 1);
          }
          drawing.drawOval(
            Rect.fromLTWH(x - 2, 24, 27, 9),
            fill..color = color,
          );
          drawing.drawOval(
            Rect.fromLTWH(x - 1, 24 - height, 25, 8),
            fill..color = color,
          );
          drawing.drawOval(
            Rect.fromLTWH(x + 6, 25 - height, 11, 4),
            fill..color = forest,
          );
        }
      case 'tech':
        block(-37, -28, 48, 58, accent);
        block(-33, -23, 40, 42, forest);
        block(-27, -15, 27, 3, glacier);
        block(-27, -7, 19, 3, sage);
        block(3, -13, 35, 43, glacier);
        block(7, -8, 27, 31, canvas);
        drawing.drawCircle(const Offset(20, 27), 2, fill..color = ink);
      case 'hardware':
        block(-43, 0, 86, 31, accent);
        block(-15, -11, 30, 14, sage);
        block(-10, -7, 20, 7, forest);
        block(-43, 7, 86, 4, forest);
        block(-16, 11, 32, 11, canvas, 3);
        drawing.save();
        drawing.rotate(-.42);
        block(-6, -41, 13, 38, glacier);
        block(-17, -43, 36, 10, sage);
        drawing.restore();
      case 'food':
        drawing.drawOval(
          const Rect.fromLTWH(-43, -17, 86, 53),
          fill..color = sage,
        );
        drawing.drawOval(
          const Rect.fromLTWH(-34, -11, 68, 39),
          fill..color = forest,
        );
        for (final (x, y, color) in [
          (-18.0, 4.0, warning),
          (2.0, -3.0, danger),
          (16.0, 9.0, success),
          (-3.0, 15.0, brandGreen),
        ]) {
          drawing.drawCircle(Offset(x, y), 10, fill..color = color);
        }
      default:
        block(-37, -24, 45, 53, glacier);
        block(-23, -24, 12, 18, sage, 2);
        block(3, -7, 35, 35, accent);
        block(14, -7, 10, 14, forest, 2);
    }
    if (variant.isNotEmpty) {
      drawing.drawCircle(const Offset(39, -33), 3.5, fill..color = accent);
    }
    drawing.restore();
  }

  @override
  bool shouldRepaint(_BusinessArtPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.variant != variant;
}
