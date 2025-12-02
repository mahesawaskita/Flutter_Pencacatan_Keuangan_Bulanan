// lib/theme/theme.dart
import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF5A90CC); // Biru utama
  static const Color secondary = Color(0xFFEAF2F8); // Latar lembut
  static const Color accent = Color(0xFFB3CDE0); // Aksen biru muda
  static const Color darkText = Color(0xFF1E3A5F); // Teks utama
  static const Color lightText = Color(0xFF8A9BB5); // Teks sekunder
  static const Color success = Color(0xFF5DB075); // Hijau (misal profit)
  static const Color warning = Color(0xFFECA861); // Oranye (pengeluaran)
}

ThemeData buildTheme({bool isDark = false}) {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: isDark
        ? const Color(0xFF1A1A1A)
        : AppColors.secondary,
    fontFamily: 'Poppins',
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      brightness: isDark ? Brightness.dark : Brightness.light,
    ),
    textTheme: TextTheme(
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: isDark ? Colors.white : AppColors.darkText,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        color: isDark ? Colors.white70 : AppColors.darkText,
      ),
    ),
  );
}
