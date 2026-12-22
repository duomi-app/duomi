import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Palette chaude et apaisante de Duomi : pêche, terracotta, crème.
class DuomiColors {
  static const cream = Color(0xFFFFF8F1);
  static const card = Color(0xFFFFFFFF);
  static const peach = Color(0xFFFFE3D3);
  static const peachDeep = Color(0xFFF9C9AE);
  static const terracotta = Color(0xFFC8553D);
  static const terracottaDark = Color(0xFF9E3F2C);
  static const ink = Color(0xFF3B2A26);
  static const inkSoft = Color(0xFF7A6560);
  static const line = Color(0xFFF0E2D8);
  static const sage = Color(0xFF7A9E7E);
  static const sun = Color(0xFFF2B544);
  static const rain = Color(0xFF6C8EBF);
  static const storm = Color(0xFF5B4E7A);

  static const green = Color(0xFF5E9E6E);
  static const yellow = Color(0xFFE3A93B);
  static const red = Color(0xFFD0604B);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: DuomiColors.terracotta,
      primary: DuomiColors.terracotta,
      surface: DuomiColors.cream,
    ),
    scaffoldBackgroundColor: DuomiColors.cream,
  );
  final body = GoogleFonts.nunitoTextTheme(base.textTheme).apply(
    bodyColor: DuomiColors.ink,
    displayColor: DuomiColors.ink,
  );
  TextStyle serif(double size, {FontWeight weight = FontWeight.w600}) =>
      GoogleFonts.fraunces(fontSize: size, fontWeight: weight, color: DuomiColors.ink, height: 1.2);

  return base.copyWith(
    textTheme: body.copyWith(
      displaySmall: serif(34),
      headlineMedium: serif(28),
      headlineSmall: serif(23),
      titleLarge: serif(20),
      titleMedium: body.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      bodyLarge: body.bodyLarge?.copyWith(fontSize: 17, height: 1.45),
      bodyMedium: body.bodyMedium?.copyWith(fontSize: 15, height: 1.45),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: DuomiColors.cream,
      surfaceTintColor: Colors.transparent,
      foregroundColor: DuomiColors.ink,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: serif(19),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: DuomiColors.terracotta,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: GoogleFonts.nunito(fontSize: 17, fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: DuomiColors.terracottaDark,
        minimumSize: const Size.fromHeight(54),
        side: const BorderSide(color: DuomiColors.peachDeep, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: DuomiColors.terracottaDark,
        textStyle: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: DuomiColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: DuomiColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: DuomiColors.terracotta, width: 1.6),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: DuomiColors.peach,
      labelTextStyle: WidgetStatePropertyAll(
        GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w700, color: DuomiColors.ink),
      ),
    ),
    dividerTheme: const DividerThemeData(color: DuomiColors.line, thickness: 1),
  );
}
