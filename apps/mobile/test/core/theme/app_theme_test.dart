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
      expect(scheme.error, const Color(0xFFB42222));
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
}
