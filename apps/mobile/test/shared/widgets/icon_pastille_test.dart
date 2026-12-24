import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:immodesk_mobile/core/theme/app_theme.dart';
import 'package:immodesk_mobile/shared/widgets/icon_pastille.dart';

void main() {
  testWidgets('pastille : icône rose encre sur rose doux', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: IconPastille(Icons.home_outlined)),
      ),
    );
    final icon = tester.widget<Icon>(find.byIcon(Icons.home_outlined));
    expect(icon.color, AppTheme.roseEncre);
    final box = tester.widget<Container>(find.byType(Container).first);
    expect((box.decoration! as BoxDecoration).color, AppTheme.roseDoux);
  });
}
