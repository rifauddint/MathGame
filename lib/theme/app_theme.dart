import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const Color oceanDeep = Color(0xFF0A4D68);
  static const Color oceanMid = Color(0xFF088395);
  static const Color oceanLight = Color(0xFF05BFDB);
  static const Color skyTop = Color(0xFF38BDF8);
  static const Color skyBottom = Color(0xFFBAE6FD);

  static const Color emerald = Color(0xFF10B981);
  static const Color coral = Color(0xFFF97316);
  static const Color sapphire = Color(0xFF3B82F6);
  static const Color amber = Color(0xFFF59E0B);
  static const Color lavender = Color(0xFF8B5CF6);

  static const Color creamBg = Color(0xFFF8FAFC);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color inkDark = Color(0xFF0F172A);
  static const Color inkMuted = Color(0xFF64748B);

  static ThemeData buildTheme() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: oceanMid,
        brightness: Brightness.light,
        primary: oceanMid,
        secondary: coral,
        surface: creamBg,
      ),
      scaffoldBackgroundColor: creamBg,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        foregroundColor: inkDark,
        titleTextStyle: TextStyle(
          color: inkDark,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
