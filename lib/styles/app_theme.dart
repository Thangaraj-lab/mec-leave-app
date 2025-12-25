import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color accentPrimary = Color(0xFF38BDF8);
  static const Color accentPrimaryEnd = Color(0xFF6366F1);
  static const Color accentSecondary = Color(0xFFF472B6);
  static const Color borderSoft = Color(0x3394A3B8);
  static const Color borderStrong = Color(0x5994A3B8);
  static const Color surfaceCard = Color(0xF20F172A);
  static const Color surfacePanel = Color(0xEB090E1E);

  static ThemeData buildTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = GoogleFonts.spaceGroteskTextTheme(base.textTheme).apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );

    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      textTheme: textTheme,
      colorScheme: ColorScheme.dark(
        primary: accentPrimary,
        secondary: accentSecondary,
        surface: surfacePanel,
        outline: borderStrong,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x99020517),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: borderSoft),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: borderSoft),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: accentPrimary),
        ),
        labelStyle: const TextStyle(color: textMuted),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: const Color(0xB5020617),
        labelStyle: const TextStyle(color: textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentPrimary,
          foregroundColor: const Color(0xFF011627),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          minimumSize: const Size(64, 46),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shadowColor: accentPrimary.withOpacity(0.35),
          elevation: 8,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentPrimary,
          foregroundColor: const Color(0xFF011627),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          minimumSize: const Size(64, 46),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: borderSoft),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          minimumSize: const Size(64, 46),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xCC050A14),
        indicatorColor: const Color(0xFF2A334C),
        labelTextStyle: WidgetStateProperty.all(const TextStyle(fontWeight: FontWeight.w600)),
        iconTheme: WidgetStateProperty.all(const IconThemeData(color: textPrimary)),
      ),
    );
  }

  static const BoxDecoration gradientBackground = BoxDecoration(
    gradient: RadialGradient(
      center: Alignment(-0.6, -0.6),
      radius: 1.2,
      colors: <Color>[
        Color(0xFF1B2945),
        Color(0xFF0A1326),
        Color(0xFF030711),
      ],
      stops: <double>[0.0, 0.45, 1.0],
    ),
  );

  static BoxDecoration cardDecoration({bool withGlow = true}) {
    return BoxDecoration(
      color: surfaceCard,
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: borderSoft),
      boxShadow: withGlow
          ? const [BoxShadow(color: Color(0x66000000), blurRadius: 45, offset: Offset(0, 30))]
          : null,
    );
  }

  static BoxDecoration panelDecoration() {
    return BoxDecoration(
      color: surfacePanel,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: borderSoft),
      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 40, offset: Offset(0, 25))],
    );
  }

  static TextStyle eyebrowStyle() => const TextStyle(
        letterSpacing: 4,
        fontSize: 12,
        color: Color(0xFF38BDF8),
        fontWeight: FontWeight.w600,
      );
}
