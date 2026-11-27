import 'package:flutter/material.dart';

/// Fraunces (serif souple, licence OFL : assets/fonts/Fraunces-OFL.txt) pour les titres : le ton
/// d'une ardoise de bar. Le reste garde la police du système, plus lisible en petit.
abstract final class AppFonts {
  static const family = 'Fraunces';

  static TextStyle display(TextStyle? base, {double weight = 620}) => (base ?? const TextStyle()).copyWith(
    fontFamily: family,
    fontWeight: FontWeight.w600,
    // Police variable : graisse, douceur des empattements et taille optique réglées ici.
    fontVariations: [FontVariation('wght', weight), const FontVariation('SOFT', 100), const FontVariation('opsz', 36)],
  );
}

/// Typographie : tailles raisonnables, lisibles sur mobile comme sur bureau.
TextTheme buildTextTheme(Color primary, Color secondary) {
  return TextTheme(
    headlineSmall: AppFonts.display(TextStyle(fontSize: 24, color: primary)),
    titleLarge: AppFonts.display(TextStyle(fontSize: 21, color: primary)),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: primary),
    titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primary),
    bodyLarge: TextStyle(fontSize: 15, color: primary),
    bodyMedium: TextStyle(fontSize: 14, color: primary),
    bodySmall: TextStyle(fontSize: 12.5, color: secondary),
    labelLarge: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    labelMedium: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: secondary),
    labelSmall: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: secondary),
  );
}
