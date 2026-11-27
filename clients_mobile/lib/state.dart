/// État partagé entre les onglets : données du bar, onglet actif, soirée choisie pour réserver.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import 'api.dart';

typedef Donnees = ({Infos infos, List<Soiree> soirees});

Future<Donnees> _charger() async {
  try {
    final (i, s) = await (infos(), soirees()).wait;
    return (infos: i, soirees: s);
  } on ParallelWaitError<(Infos?, List<Soiree>?), (AsyncError?, AsyncError?)> catch (e) {
    throw (e.errors.$1 ?? e.errors.$2)!.error;
  }
}

/// Chargées une fois, partagées par l'accueil, les soirées et la réservation.
Future<Donnees> donnees = _charger()..ignore();
final rechargement = ValueNotifier(0);

Future<void> recharger() async {
  donnees = _charger()..ignore();
  rechargement.value++;
  await donnees.then((_) {}, onError: (_) {});
}

const ongletAccueil = 0, ongletSoirees = 1, ongletReserver = 2;
final onglet = ValueNotifier(ongletAccueil);

/// Soirée choisie depuis sa fiche : le formulaire de réservation reprend son bar, sa date et son heure.
final soireeChoisie = ValueNotifier<Soiree?>(null);

void allerA(BuildContext context, int cible, {Soiree? pour}) {
  if (pour != null) soireeChoisie.value = pour;
  onglet.value = cible;
  Navigator.of(context).popUntil((r) => r.isFirst);
}
