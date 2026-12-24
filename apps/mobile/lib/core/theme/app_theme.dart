import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter/material.dart';

/// Thème Material 3 d'Immodesk, charte Watuneed (Polaris Artisan et Polaris Copilot),
/// alignée sur `apps/web/src/styles/tokens.css` (thème clair) : vert d'action en
/// primaire, rose encre en accent, bleu nuit pour le texte et la barre du haut.
///
/// Les couleurs sont posées explicitement (pas de `fromSeed`, qui dériverait vers
/// d'autres teintes). Contrastes : blanc sur #047857 5,48:1 ; blanc sur #BE185D 6,04:1 ;
/// #0F2A4A sur #F4F6F9 13,37:1 ; #5B6B80 sur #F4F6F9 5,03:1 ; blanc sur #0F2A4A 14,48:1.
/// Le vert vif #10B981 n'est jamais utilisé : il est réservé aux fonds sombres.
abstract final class AppTheme {
  /// --primary : #047857, action principale sur fond clair (texte blanc).
  static const Color primary = Color(0xFF047857);

  /// Survol / appui des actions principales : #065F46 (blanc dessus 7,68:1).
  static const Color primaryPressed = Color(0xFF065F46);

  /// --accent : #BE185D, rose encre (accompagnement).
  static const Color accent = Color(0xFFBE185D);

  /// --nuit : #0F2A4A, structure (barre du haut).
  static const Color nuit = Color(0xFF0F2A4A);

  /// --destructive : #B42222.
  static const Color destructive = Color(0xFFB42222);

  /// --background : #F4F6F9.
  static const Color background = Color(0xFFF4F6F9);

  /// --foreground : #0F2A4A.
  static const Color foreground = Color(0xFF0F2A4A);

  /// --muted : #EDF1F6.
  static const Color muted = Color(0xFFEDF1F6);

  /// --muted-foreground : #5B6B80.
  static const Color mutedForeground = Color(0xFF5B6B80);

  /// --secondary : #E6ECF4.
  static const Color secondary = Color(0xFFE6ECF4);

  /// --border : #E2E8F0.
  static const Color border = Color(0xFFE2E8F0);

  /// --success : #047857, indicateur fonctionnel.
  static const Color success = Color(0xFF047857);

  /// Libellé des boutons pleins : gras, comme les libellés de la charte.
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
        backgroundColor: nuit,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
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
        style:
            FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
              textStyle: onBrandTextStyle,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ).copyWith(
              backgroundColor: WidgetStateProperty.resolveWith(
                (states) =>
                    states.contains(WidgetState.pressed) ||
                        states.contains(WidgetState.hovered)
                    ? primaryPressed
                    : null,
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
