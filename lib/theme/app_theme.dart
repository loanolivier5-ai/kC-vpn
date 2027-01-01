import 'package:flutter/material.dart';

/// Palette KC-vpn — design sombre, sobre, accent vert unique.
/// Fond quasi noir, cartes ardoise, un seul vert pour les actions
/// positives, un ambre discret pour les alertes.
class KCColors {
  static const Color background = Color(0xFF121417);
  static const Color backgroundDark = Color(0xFF121417);

  static const Color card = Color(0xFF1B1E23);
  static const Color cardDark = Color(0xFF1B1E23);

  static const Color stroke = Color(0xFF2A2F36);

  static const Color navyText = Color(0xFFECEFF2);
  static const Color navyTextDark = Color(0xFFECEFF2);
  static const Color textMuted = Color(0xFF9AA3AD);

  static const Color green = Color(0xFF3FB87F);
  static const Color greenDark = Color(0xFF3FB87F);
  static const Color greenDim = Color(0xFF203D30);

  static const Color cyanDownload = Color(0xFF7C9CC4);
  static const Color orangeUpload = Color(0xFF7C9CC4);

  static const Color danger = Color(0xFFE2584C);
  static const Color warning = Color(0xFFD9A566);
}

class AppTheme {
  // Une seule apparence volontairement sombre : le thème clair retombe
  // dessus pour garder un rendu sobre et cohérent partout.
  static ThemeData light() => dark();

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: KCColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: KCColors.green,
        brightness: Brightness.dark,
        primary: KCColors.green,
        onPrimary: const Color(0xFF0B1F15),
        surface: KCColors.card,
      ),
      cardTheme: CardThemeData(
        color: KCColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: KCColors.stroke),
        ),
        margin: EdgeInsets.zero,
      ),
      textTheme: _textTheme(KCColors.navyText),
      appBarTheme: const AppBarTheme(
        backgroundColor: KCColors.background,
        foregroundColor: KCColors.navyText,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: KCColors.navyText,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: KCColors.card,
        indicatorColor: KCColors.greenDim,
        surfaceTintColor: Colors.transparent,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: states.contains(WidgetState.selected)
                  ? KCColors.green
                  : KCColors.textMuted,
            )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? KCColors.green
                  : KCColors.textMuted,
            )),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KCColors.background,
        labelStyle: const TextStyle(color: KCColors.textMuted),
        hintStyle: const TextStyle(color: KCColors.textMuted),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: KCColors.stroke),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: KCColors.green, width: 2),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: KCColors.stroke),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: KCColors.green,
          foregroundColor: const Color(0xFF0B1F15),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: KCColors.navyText,
          side: const BorderSide(color: KCColors.stroke),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: KCColors.green),
      ),
    );
  }

  static TextTheme _textTheme(Color color) {
    return TextTheme(
      headlineMedium: TextStyle(
          color: color, fontWeight: FontWeight.w700, fontSize: 26),
      titleLarge: TextStyle(
          color: color, fontWeight: FontWeight.w600, fontSize: 18),
      bodyLarge: TextStyle(color: color, fontSize: 16),
      bodyMedium: TextStyle(color: color.withOpacity(0.7), fontSize: 14),
    );
  }
}

/// Mode de thème choisi par l'utilisateur : Clair / Sombre / Système.
/// Conservé pour compatibilité avec les Réglages ; l'appli reste
/// volontairement toujours sombre (voir AppTheme.light()).
enum KCThemeMode { clair, sombre, systeme }

extension KCThemeModeX on KCThemeMode {
  ThemeMode toFlutterThemeMode() => ThemeMode.dark;
}
