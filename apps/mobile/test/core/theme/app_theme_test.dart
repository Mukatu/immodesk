import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:immodesk_mobile/core/theme/app_theme.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  final scheme = AppTheme.light().colorScheme;

  test(
    'couleurs de marque = charte du web (vert action, rose encre, bleu nuit)',
    () {
      expect(scheme.primary, const Color(0xFF047857));
      expect(scheme.secondary, const Color(0xFFBE185D));
      expect(scheme.onPrimary, Colors.white);
      expect(scheme.onSecondary, Colors.white);
      expect(scheme.error, const Color(0xFFBE185D));
      expect(scheme.errorContainer, const Color(0xFFFCE7F3));
      expect(scheme.surface, const Color(0xFFF4F6F9));
      expect(scheme.onSurface, const Color(0xFF0F2A4A));
    },
  );

  test('contrastes : texte courant AA', () {
    expect(
      _contrast(scheme.onSurface, scheme.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(scheme.onSurfaceVariant, scheme.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(_contrast(scheme.onError, scheme.error), greaterThanOrEqualTo(4.5));
    // Blanc sur vert d'action (5,48:1) et sur rose encre (6,04:1) : AA texte courant.
    expect(
      _contrast(scheme.onPrimary, scheme.primary),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(scheme.onSecondary, scheme.secondary),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(Colors.white, AppTheme.primaryPressed),
      greaterThanOrEqualTo(4.5),
    );
    expect(AppTheme.onBrandTextStyle.fontWeight, FontWeight.w700);
    final button = AppTheme.light().filledButtonTheme.style!;
    expect(button.textStyle!.resolve({})!.fontWeight, FontWeight.w700);
  });

  test('rose de la charte : navigation active, pastilles, danger', () {
    // Pastille d'icône : rose encre sur rose doux 5,14:1 (seuil 3:1 d'une icône).
    expect(
      _contrast(AppTheme.roseEncre, AppTheme.roseDoux),
      greaterThanOrEqualTo(5.1),
    );
    // Icône blanche sur le rose #EC4899 : 3,53:1, seuil 3:1 (jamais de petit texte).
    expect(_contrast(Colors.white, AppTheme.rose), greaterThanOrEqualTo(3.5));
    final nav = AppTheme.light().navigationBarTheme;
    expect(nav.indicatorColor, AppTheme.rose);
    expect(nav.backgroundColor, AppTheme.nuit);
    // Libellés sur nuit : blanc 14,48:1, inactif 8,36:1.
    expect(_contrast(Colors.white, AppTheme.nuit), greaterThanOrEqualTo(14));
    expect(
      _contrast(AppTheme.navUnselected, AppTheme.nuit),
      greaterThanOrEqualTo(8),
    );
    expect(scheme.onErrorContainer, AppTheme.roseEncre);
    expect(
      _contrast(scheme.onErrorContainer, scheme.errorContainer),
      greaterThanOrEqualTo(4.5),
    );
  });
}
