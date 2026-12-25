import 'package:material_ui/material_ui.dart';

abstract final class Palette {
  static const aubergine = Color(0xFF4A2545);
  static const apricot = Color(0xFFF2A65A);
  static const paper = Color(0xFFF4F2F6);
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1F1722);
  static const muted = Color(0xFF6E6573);
  static const line = Color(0xFFE4E0E8);
  static const sage = Color(0xFF6F9A83);
  static const slate = Color(0xFF8A8FA3);
  static const brick = Color(0xFFB5523B);
}

abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 32.0;
}

const radius = 12.0;
const touchTarget = 48.0;
const serif = 'Literata';
const sans = 'Inter';
const tabular = [FontFeature.tabularFigures()];

/// Bottom padding that keeps the last item clear of a floating button.
const fabClearance = 88.0;

TextStyle _serif(double size, FontWeight weight, [double height = 1.25]) =>
    TextStyle(
      fontFamily: serif,
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: Palette.ink,
    );

TextStyle _sans(
  double size, [
  FontWeight weight = FontWeight.w400,
  Color color = Palette.ink,
]) => TextStyle(
  fontFamily: sans,
  fontSize: size,
  fontWeight: weight,
  height: 1.4,
  color: color,
);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: Palette.aubergine).copyWith(
    primary: Palette.aubergine,
    onPrimary: Palette.card,
    secondary: Palette.apricot,
    onSecondary: Palette.ink,
    secondaryContainer: const Color(0xFFFCE7D1),
    onSecondaryContainer: Palette.ink,
    surface: Palette.paper,
    onSurface: Palette.ink,
    onSurfaceVariant: Palette.muted,
    surfaceContainerLowest: Palette.card,
    surfaceContainerLow: Palette.card,
    surfaceContainer: Palette.card,
    surfaceContainerHigh: Palette.card,
    surfaceContainerHighest: const Color(0xFFEAE6EE),
    outline: Palette.slate,
    outlineVariant: Palette.line,
    error: Palette.brick,
  );
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radius),
  );
  const buttonSize = Size(touchTarget, touchTarget);
  return ThemeData(
    colorScheme: scheme,
    fontFamily: sans,
    scaffoldBackgroundColor: Palette.paper,
    textTheme: TextTheme(
      displayLarge: _serif(64, FontWeight.w600, 1.1),
      displaySmall: _serif(36, FontWeight.w700, 1.15),
      headlineMedium: _serif(28, FontWeight.w700),
      headlineSmall: _serif(22, FontWeight.w700),
      titleLarge: _serif(20, FontWeight.w600),
      titleMedium: _serif(16, FontWeight.w600, 1.3),
      titleSmall: _sans(14, FontWeight.w600),
      bodyLarge: _sans(16),
      bodyMedium: _sans(14),
      bodySmall: _sans(12, FontWeight.w400, Palette.muted),
      labelLarge: _sans(14, FontWeight.w600),
      labelMedium: _sans(12, FontWeight.w500),
      labelSmall: _sans(11, FontWeight.w500, Palette.muted),
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: Palette.paper,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: _serif(22, FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: Palette.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: shape,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: buttonSize, shape: shape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: shape,
        side: const BorderSide(color: Palette.line),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: buttonSize, shape: shape),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Palette.card,
      selectedColor: scheme.secondaryContainer,
      side: const BorderSide(color: Palette.line),
      shape: shape,
      labelStyle: _sans(13, FontWeight.w500),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Palette.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: const BorderSide(color: Palette.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: const BorderSide(color: Palette.line),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Palette.apricot,
      foregroundColor: Palette.ink,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Palette.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.secondaryContainer,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Palette.paper,
      showDragHandle: true,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: Palette.apricot,
      linearTrackColor: Palette.line,
    ),
    dividerTheme: const DividerThemeData(color: Palette.line, space: 1),
  );
}
