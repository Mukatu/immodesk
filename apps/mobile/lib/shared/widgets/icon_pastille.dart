import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Pastille d'icône d'accompagnement de la charte : icône rose encre (#BE185D) sur
/// rose doux (#FCE7F3), 5,14:1 (seuil 3:1 d'une icône). Pour les icônes de listes et
/// de tuiles ; jamais une action (l'action reste le vert #047857).
class IconPastille extends StatelessWidget {
  const IconPastille(this.icon, {super.key, this.size = 40});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppTheme.roseDoux,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: AppTheme.roseEncre, size: size * 0.55),
    );
  }
}
