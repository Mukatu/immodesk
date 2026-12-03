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

  test('couleurs de marque = charte du web (rose primaire, bleu accent)', () {
    expect(scheme.primary, const Color(0xFFEC4699));
    expect(scheme.secondary, const Color(0xFF3C83F6));
    expect(scheme.onPrimary, Colors.white);
    expect(scheme.onSecondary, Colors.white);
    expect(scheme.error, const Color(0xFFB42222));
    expect(scheme.surface, const Color(0xFFF7F8F7));
    expect(scheme.onSurface, const Color(0xFF19241F));
  });

  test(
    'contrastes : texte courant AA, texte de marque en gras (grand texte)',
    () {
      expect(
        _contrast(scheme.onSurface, scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(scheme.onSurfaceVariant, scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(scheme.onError, scheme.error),
        greaterThanOrEqualTo(4.5),
      );
      // Blanc sur rose / bleu : sous 4,5:1 mais au-dessus de 3:1, d'où le gras.
      expect(
        _contrast(scheme.onPrimary, scheme.primary),
        greaterThanOrEqualTo(3),
      );
      expect(
        _contrast(scheme.onSecondary, scheme.secondary),
        greaterThanOrEqualTo(3),
      );
      expect(AppTheme.onBrandTextStyle.fontWeight, FontWeight.w700);
      final button = AppTheme.light().filledButtonTheme.style!;
      expect(button.textStyle!.resolve({})!.fontWeight, FontWeight.w700);
    },
  );
}
