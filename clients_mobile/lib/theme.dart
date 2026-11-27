/// « Comptoir de nuit » : la salle d'un bar le soir, éclairée par des suspensions ambrées.
/// Mêmes couleurs que l'application de gestion (`frontend/lib/app/theme/colors.dart`).
library;

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const nuit = Color(0xFF1A0F1D); // fond
const velours = Color(0xFF261729); // surfaces
const veloursHaut = Color(0xFF311F35);
const filet = Color(0xFF3D2B42); // bordures
const ambre = Color(0xFFF4B544); // lumière des lampes, actions
const vanille = Color(0xFFF6E9D6); // texte
const fumee = Color(0xFFB9A6BC); // texte secondaire
const litchi = Color(0xFFEE7A8E); // soirées, « ce soir »
const erreur = Color(0xFFF0616D);

/// Durées : un retour d'action est court, une entrée en scène plus lente.
const court = Duration(milliseconds: 220);
const moyen = Duration(milliseconds: 420);

/// L'appareil demande moins d'animations : on affiche directement l'état final.
bool calme(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// Fraunces : serif souple, le ton d'une ardoise de bar. Réservée aux titres et aux dates.
TextStyle fraunces(double taille, {double poids = 600, Color couleur = vanille, bool italique = false}) => TextStyle(
  fontFamily: 'Fraunces',
  fontSize: taille,
  height: 1.08,
  color: couleur,
  fontStyle: italique ? FontStyle.italic : FontStyle.normal,
  letterSpacing: taille >= 32 ? -0.6 : 0,
  fontVariations: [
    FontVariation('wght', poids),
    const FontVariation('SOFT', 100),
    FontVariation('opsz', taille.clamp(9, 144).toDouble()),
  ],
);

final theme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: nuit,
  colorScheme: const ColorScheme.dark(
    primary: ambre,
    onPrimary: nuit,
    secondary: litchi,
    onSecondary: nuit,
    surface: velours,
    onSurface: vanille,
    onSurfaceVariant: fumee,
    outline: filet,
    error: erreur,
  ),
  textTheme: Typography.whiteMountainView.apply(bodyColor: vanille, displayColor: vanille),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: velours,
    labelStyle: const TextStyle(color: fumee),
    hintStyle: TextStyle(color: fumee.withValues(alpha: .7)),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: filet),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: filet),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: ambre, width: 1.6),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: ambre,
      foregroundColor: nuit,
      minimumSize: const Size.fromHeight(54),
      shape: const StadiumBorder(),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: ambre, minimumSize: const Size(48, 48)),
  ),
  navigationBarTheme: NavigationBarThemeData(
    iconTheme: WidgetStateProperty.resolveWith(
      (etats) => IconThemeData(color: etats.contains(WidgetState.selected) ? nuit : fumee),
    ),
  ),
  snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: veloursHaut),
);

/// Surface translucide floutée (barre de navigation flottante).
class Verre extends StatelessWidget {
  const Verre({super.key, required this.child, this.rayon = 999});
  final Widget child;
  final double rayon;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(rayon);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: const [
          BoxShadow(color: Color(0x99000000), blurRadius: 40, offset: Offset(0, 14), spreadRadius: -14),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: velours.withValues(alpha: .82),
              borderRadius: r,
              border: Border.all(color: vanille.withValues(alpha: .08)),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

// --- Dates en français, écrites comme sur une affiche -------------------------------------------

final _jour = DateFormat('EEEE d MMMM', 'fr');
final _jourCourt = DateFormat('EEE', 'fr');
final _mois = DateFormat('MMM', 'fr');

/// « 21 h », « 21 h 30 ».
String heure(DateTime d) => d.minute == 0 ? '${d.hour} h' : '${d.hour} h ${d.minute.toString().padLeft(2, '0')}';

bool memeJour(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// « ce soir », « demain », ou « vendredi 31 décembre ».
String jour(DateTime d) {
  final maintenant = DateTime.now();
  if (memeJour(d, maintenant)) return 'ce soir';
  if (memeJour(d, maintenant.add(const Duration(days: 1)))) return 'demain';
  return _jour.format(d);
}

String jourCourt(DateTime d) => _jourCourt.format(d).replaceAll('.', '');
String mois(DateTime d) => _mois.format(d).replaceAll('.', '');

String majuscule(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// État vide ou erreur : une illustration, une phrase, une action.
class Message extends StatelessWidget {
  const Message({super.key, required this.illustration, required this.texte, this.action});
  final Widget illustration;
  final String texte;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(
        children: [
          illustration,
          const SizedBox(height: 16),
          Text(
            texte,
            textAlign: TextAlign.center,
            style: const TextStyle(color: fumee, fontSize: 15, height: 1.45),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}
