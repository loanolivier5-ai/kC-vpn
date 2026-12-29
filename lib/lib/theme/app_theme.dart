import 'package:flutter/material.dart';

/// Palette de couleurs KC-vpn.
/// Reprend le design des maquettes : fond gris clair, cartes blanches
/// arrondies, texte bleu nuit, accents verts pour les actions positives.
class KCColors {
  static const Color background = Color(0xFFF2F3F7);
  static const Color backgroundDark = Color(0xFF14161C);

  static const Color card = Color(0xFFFFFFFF);
  static const Color cardDark = Color(0xFF1E2027);

  static const Color navyText = Color(0xFF1A2238);
  static const Color navyTextDark = Color(0xFFE8EAF0);

  static const Color green = Color(0xFF2ECC71);
  static const Color greenDark = Color(0xFF27AE60);

  static const Color cyanDownload = Color(0xFF17C9D6);
  static const Color orangeUpload = Color(0xFFFF8A3D);

  static const Color danger = Color(0xFFE74C3C);
  static const Color warning = Color(0xFFF1C40F);
}

class AppTheme {
  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: KCColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: KCColors.green,
        brightness: Brightness.light,
        primary: KCColors.green,
        onPrimary: Colors.white,
        surface: KCColors.card,
      ),
      cardTheme: CardThemeData(
        color: KCColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        margin: EdgeInsets.zero,
      ),
      textTheme: _textTheme(KCColors.navyText),
      appBarTheme: const AppBarTheme(
        backgroundColor: KCColors.background,
        foregroundColor: KCColors.navyText,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: KCColors.card,
        indicatorColor: KCColors.green.withOpacity(0.15),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: KCColors.green,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: KCColors.backgroundDark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: KCColors.greenDark,
        brightness: Brightness.dark,
        primary: KCColors.greenDark,
        onPrimary: Colors.white,
        surface: KCColors.cardDark,
      ),
      cardTheme: CardThemeData(
        color: KCColors.cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        margin: EdgeInsets.zero,
      ),
      textTheme: _textTheme(KCColors.navyTextDark),
      appBarTheme: const AppBarTheme(
        backgroundColor: KCColors.backgroundDark,
        foregroundColor: KCColors.navyTextDark,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: KCColors.cardDark,
        indicatorColor: KCColors.greenDark.withOpacity(0.25),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: KCColors.greenDark,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  static TextTheme _textTheme(Color color) {
    return TextTheme(
      headlineMedium: TextStyle(
          color: color, fontWeight: FontWeight.bold, fontSize: 24),
      titleLarge: TextStyle(
          color: color, fontWeight: FontWeight.w600, fontSize: 18),
      bodyLarge: TextStyle(color: color, fontSize: 16),
      bodyMedium: TextStyle(color: color.withOpacity(0.8), fontSize: 14),
    );
  }
}

/// Mode de thème choisi par l'utilisateur : Clair / Sombre / Système.
enum KCThemeMode { clair, sombre, systeme }

extension KCThemeModeX on KCThemeMode {
  ThemeMode toFlutterThemeMode() {
    switch (this) {
      case KCThemeMode.clair:
        return ThemeMode.light;
      case KCThemeMode.sombre:
        return ThemeMode.dark;
      case KCThemeMode.systeme:
        return ThemeMode.system;
    }
  }
}
