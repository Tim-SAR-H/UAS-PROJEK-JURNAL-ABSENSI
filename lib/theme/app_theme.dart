import 'package:flutter/material.dart';

class AppTheme {
  // Warna Utama & Permukaan
  static const Color primaryColor = Color(0xFF3B5BDB);
  static const Color primaryLight = Color(0xFFEEF2FF);
  static const Color scaffoldBackground = Color(0xFFF6F8FC);
  static const Color cardBackground = Colors.white;
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color borderColor = Color(0xFFE2E8F0);

  // Warna Teks (Kontras WCAG AA+)
  static const Color inkPrimary = Color(0xFF0F172A);
  static const Color inkSecondary = Color(0xFF64748B);
  static const Color inkMuted = Color(0xFF94A3B8);

  // Warna Status Pastel
  static const Color hadirBg = Color(0xFFEBF9F0);
  static const Color hadirText = Color(0xFF2E7D32);

  static const Color izinBg = Color(0xFFFFF8E6);
  static const Color izinText = Color(0xFFB7791F);

  static const Color sakitBg = Color(0xFFEEF6FF);
  static const Color sakitText = Color(0xFF1D6FD8);

  static const Color alpaBg = Color(0xFFFEEFEF);
  static const Color alpaText = Color(0xFFC62828);

  /// Bayangan halus untuk kartu dan permukaan melayang.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];

  /// Urutan status absensi yang dipakai di seluruh aplikasi.
  static const List<String> statuses = ['Hadir', 'Izin', 'Sakit', 'Alpa'];

  /// Warna tinta (teks, ikon) untuk tiap status.
  static Color statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'HADIR':
        return hadirText;
      case 'IZIN':
        return izinText;
      case 'SAKIT':
        return sakitText;
      case 'ALPA':
      case 'ALPHA':
        return alpaText;
      default:
        return primaryColor;
    }
  }

  /// Warna latar pastel untuk tiap status.
  static Color statusBackground(String status) {
    switch (status.toUpperCase()) {
      case 'HADIR':
        return hadirBg;
      case 'IZIN':
        return izinBg;
      case 'SAKIT':
        return sakitBg;
      case 'ALPA':
      case 'ALPHA':
        return alpaBg;
      default:
        return primaryLight;
    }
  }

  /// Ikon untuk tiap status.
  static IconData statusIcon(String status) {
    switch (status.toUpperCase()) {
      case 'HADIR':
        return Icons.check_circle_outline_rounded;
      case 'IZIN':
        return Icons.description_outlined;
      case 'SAKIT':
        return Icons.thermostat_outlined;
      case 'ALPA':
      case 'ALPHA':
        return Icons.cancel_outlined;
      default:
        return Icons.circle_outlined;
    }
  }

  static ThemeData get light {
    return ThemeData(
      useMaterial3: false,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: scaffoldBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: inkPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: inkPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderColor, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        hintStyle: const TextStyle(color: inkMuted, fontSize: 14),
        labelStyle: const TextStyle(color: inkSecondary, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderColor),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: primaryColor, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: alpaText, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: alpaText, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            letterSpacing: 0.1,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: inkPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
