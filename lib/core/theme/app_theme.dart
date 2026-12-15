import 'package:material_ui/material_ui.dart';

const forest = Color(0xFF132D32);
const brandGreen = Color(0xFFD7FA83);
const canvas = Color(0xFF0B1D21);
const border = Color(0xFF2B4547);
const elevatedSurface = Color(0xFF1C4145);
const glacier = Color(0xFF73B9CE);
const sage = Color(0xFFDCE8D3);
const ink = Color(0xFFF4F4EB);
const mutedInk = Color(0xFF9BB2AE);
const success = Color(0xFF62D6A0);
const warning = Color(0xFFF2C66D);
const danger = Color(0xFFF27D85);

final _scheme =
    ColorScheme.fromSeed(
      seedColor: brandGreen,
      brightness: Brightness.dark,
    ).copyWith(
      primary: brandGreen,
      onPrimary: canvas,
      primaryContainer: elevatedSurface,
      onPrimaryContainer: brandGreen,
      secondary: glacier,
      onSecondary: canvas,
      tertiary: sage,
      surface: forest,
      surfaceContainerHigh: elevatedSurface,
      onSurface: ink,
      onSurfaceVariant: mutedInk,
      outline: border,
      outlineVariant: border,
      error: danger,
      onError: canvas,
    );

final appTheme = ThemeData(
  colorScheme: _scheme,
  fontFamily: 'Manrope',
  scaffoldBackgroundColor: canvas,
  appBarTheme: const AppBarTheme(
    backgroundColor: forest,
    foregroundColor: ink,
    surfaceTintColor: Colors.transparent,
    centerTitle: false,
  ),
  textTheme: const TextTheme(
    headlineMedium: TextStyle(
      fontFamily: 'Space Grotesk',
      fontWeight: FontWeight.w700,
      letterSpacing: -0.7,
    ),
    headlineSmall: TextStyle(
      fontFamily: 'Space Grotesk',
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
    ),
    titleLarge: TextStyle(
      fontFamily: 'Space Grotesk',
      fontWeight: FontWeight.w700,
    ),
    titleMedium: TextStyle(fontWeight: FontWeight.w600),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: forest,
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
    backgroundColor: forest,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
  ),
  cardTheme: CardThemeData(
    color: forest,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: border),
      borderRadius: BorderRadius.circular(18),
    ),
  ),
);
