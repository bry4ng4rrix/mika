import 'package:flutter/material.dart';

/// Palette « comptoir de nuit » : la salle d'un bar le soir, éclairée par des suspensions ambrées.
///
/// - Thème sombre (par défaut) : fond prune très sombre, texte vanille, actions couleur ambre
///   (la lumière des lampes, le rhum arrangé). Moins éblouissant derrière un comptoir peu éclairé.
/// - Thème clair : fond lavande très pâle, actions prune.
/// - Quelques couleurs sémantiques réservées aux états (succès, attention, erreur), communes aux deux.
///
/// Pour changer l'apparence de toute l'application, modifier uniquement ce fichier.
abstract final class AppColors {
  // --- Thème sombre (par défaut) : nuit de prune ---------------------------------------------
  static const background = Color(0xFF1A0F1D); // nuit de prune
  static const surface = Color(0xFF221526); // velours : cartes, menu latéral, barres
  static const surfaceHigh = Color(0xFF2C1D31); // champs de saisie, éléments survolés
  static const surfaceHighest = Color(0xFF37263C);
  static const border = Color(0xFF3D2B42);

  static const accent = Color(0xFFF4B544); // ambre : actions principales, éléments actifs
  static const onAccent = Color(0xFF1A0F1D);
  static const accentSoft = Color(0xFF3F2C34); // fond des éléments sélectionnés (menu, puces)
  static const accentMuted = Color(0xFF4A3550);

  static const textPrimary = Color(0xFFF6E9D6); // vanille
  static const textSecondary = Color(0xFFB9A6BC); // fumée
  static const textMuted = Color(0xFF7E6A82);

  /// Soirées et événements (« ce soir », réservation liée à une soirée).
  static const litchi = Color(0xFFEE7A8E);

  // --- Thème clair ----------------------------------------------------------------------------
  static const lightBackground = Color(0xFFF7F2F6);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceHigh = Color(0xFFEFE6EE);
  static const lightBorder = Color(0xFFDCCCDA);
  static const lightTextPrimary = Color(0xFF24142A);
  static const lightTextSecondary = Color(0xFF5E4B63);

  static const primary = Color(0xFF6B2A5F); // prune : actions principales du thème clair
  static const primaryDark = Color(0xFF4A1C41);
  static const primarySoft = Color(0xFFF1DDEB);

  // --- Couleurs sémantiques (états uniquement) ------------------------------------------------
  static const success = Color(0xFF22A06B); // payé, stock disponible
  static const warning = Color(0xFFEA8A3A); // stock faible, paiement partiel
  static const danger = Color(0xFFE5484D); // erreur, suppression, rupture, dette

  // --- Ticket de caisse (aperçu de la facture, identique dans les deux thèmes) ----------------
  static const receiptPaper = Color(0xFFFFFFFF);
  static const receiptInk = Color(0xFF1A1A1A);
}
