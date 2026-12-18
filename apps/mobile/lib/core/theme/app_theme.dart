import 'package:flutter/material.dart';

/// Thème Material 3 d'Immodesk, aligné sur la charte du web
/// (`apps/web/src/styles/tokens.css`, thème clair) : rose en primaire, bleu en accent.
///
/// Les couleurs sont posées explicitement (pas de `fromSeed`, qui dériverait vers
/// d'autres teintes). Le blanc sur le rose (3,56:1) et sur le bleu (3,64:1) est sous
/// 4,5:1 : comme sur le web, ce texte est en gras (catégorie « grand texte » du WCAG,
/// seuil 3:1), voir [onBrandTextStyle].
abstract final class AppTheme {
  /// --primary : hsl(330 81% 60%).
  static const Color primary = Color(0xFFEC4699);

  /// --accent : hsl(217 91% 60%).
  static const Color accent = Color(0xFF3C83F6);

  /// --destructive : hsl(0 68% 42%).
  static const Color destructive = Color(0xFFB42222);

  /// --background : hsl(150 10% 97%).
  static const Color background = Color(0xFFF7F8F7);

  /// --foreground : hsl(150 18% 12%).
  static const Color foreground = Color(0xFF19241F);

  /// --muted : hsl(150 10% 95%).
  static const Color muted = Color(0xFFF1F4F2);

  /// --muted-foreground : hsl(150 8% 42%).
  static const Color mutedForeground = Color(0xFF63746B);

  /// --secondary : hsl(36 32% 94%).
  static const Color secondary = Color(0xFFF5F1EB);

  /// --border : hsl(150 12% 87%).
  static const Color border = Color(0xFFDAE2DE);

  /// --success : #047857 (hsl(162 94% 24%)), indicateur fonctionnel et non couleur de marque.
  static const Color success = Color(0xFF047857);

  /// Texte blanc sur aplat rose ou bleu : gras, comme sur le web.
  static const TextStyle onBrandTextStyle = TextStyle(
    fontWeight: FontWeight.w700,
  );

  static ThemeData light() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: primary,
      onPrimary: Colors.white,
      secondary: accent,
      onSecondary: Colors.white,
      tertiary: secondary,
      onTertiary: foreground,
      error: destructive,
      onError: Colors.white,
      surface: background,
      onSurface: foreground,
      onSurfaceVariant: mutedForeground,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Colors.white,
      surfaceContainer: muted,
      surfaceContainerHigh: muted,
      surfaceContainerHighest: muted,
      secondaryContainer: secondary,
      onSecondaryContainer: foreground,
      outline: mutedForeground,
      outlineVariant: border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        filled: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: onBrandTextStyle,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
    );
  }
}
