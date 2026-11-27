/// Thème sombre : noir et gris neutres, actions en blanc (comme l'application de gestion).
/// La lumière chaude n'apparaît que dans les illustrations (lampes, verres).
library;

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const nuit = Color(0xFF000000); // fond
const velours = Color(0xFF111111); // surfaces
const veloursHaut = Color(0xFF1C1C1C);
const filet = Color(0xFF2A2A2A); // bordures
const accent = Color(0xFFF2F2F2); // actions, éléments choisis (texte noir dessus)
const vanille = Color(0xFFEDEDED); // texte
const fumee = Color(0xFFA3A3A3); // texte secondaire
const lumiere = Color(0xFFF4B544); // lumière des lampes : illustrations seulement
const erreur = Color(0xFFF0616D);

/// Durées : un retour d'action est court, une entrée en scène plus lente.
const court = Duration(milliseconds: 220);
const moyen = Duration(milliseconds: 420);

/// L'appareil demande moins d'animations : on affiche directement l'état final.
bool calme(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// Titres et dates : police du système, en gras.
TextStyle titreStyle(double taille, {double poids = 600, Color couleur = vanille, bool italique = false}) => TextStyle(
  fontSize: taille,
  height: 1.1,
  color: couleur,
  fontWeight: FontWeight.values[((poids / 100).round() - 1).clamp(0, 8)],
  fontStyle: italique ? FontStyle.italic : FontStyle.normal,
  letterSpacing: taille >= 32 ? -0.5 : 0,
);

final theme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: nuit,
  colorScheme: const ColorScheme.dark(
    primary: accent,
    onPrimary: nuit,
    secondary: accent,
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
      borderSide: const BorderSide(color: accent, width: 1.6),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: accent,
      foregroundColor: nuit,
      minimumSize: const Size.fromHeight(54),
      shape: const StadiumBorder(),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: accent, minimumSize: const Size(48, 48)),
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
