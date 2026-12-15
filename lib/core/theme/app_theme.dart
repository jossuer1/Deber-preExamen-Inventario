import 'package:material_ui/material_ui.dart';

const forest = Color(0xFF153B33);
const brandGreen = Color(0xFF116550);
const canvas = Color(0xFFF3F6F3);
const border = Color(0xFFDCE5DE);

final _scheme = ColorScheme.fromSeed(seedColor: brandGreen).copyWith(
  primary: brandGreen,
  primaryContainer: const Color(0xFFDDF3E7),
  onPrimaryContainer: const Color(0xFF104D3D),
  surface: Colors.white,
  onSurface: const Color(0xFF172B25),
  onSurfaceVariant: const Color(0xFF496158),
  outline: border,
);

final appTheme = ThemeData(
  colorScheme: _scheme,
  scaffoldBackgroundColor: canvas,
  appBarTheme: const AppBarTheme(
    backgroundColor: forest,
    foregroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    centerTitle: false,
  ),
  textTheme: const TextTheme(
    headlineMedium: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.7),
    headlineSmall: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4),
    titleLarge: TextStyle(fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontWeight: FontWeight.w600),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFFF7FAF7),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: border),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: border),
      borderRadius: BorderRadius.circular(18),
    ),
  ),
);
