import 'package:material_ui/material_ui.dart';

final appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF047857))
      .copyWith(
        primary: const Color(0xFF047857),
        primaryContainer: const Color(0xFFECFDF5),
        onPrimaryContainer: const Color(0xFF047857),
        surface: const Color(0xFFF8FAFC),
        onSurface: const Color(0xFF1E293B),
      ),
  scaffoldBackgroundColor: const Color(0xFFF8FAFC),
);
