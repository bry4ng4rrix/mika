import 'package:flutter/material.dart';

import '../api.dart';
import '../billet.dart';
import '../illustrations.dart';
import '../state.dart';
import '../theme.dart';
import 'soirees.dart';

class AccueilEcran extends StatelessWidget {
  const AccueilEcran({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: rechargement,
      builder: (context, _, _) => FutureBuilder(
        future: donnees,
        builder: (context, snap) {
          final d = snap.data;
          return RefreshIndicator(
            color: accent,
            onRefresh: recharger,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 120),
              children: [
                SceneComptoir(
                  hauteur: 300 + MediaQuery.paddingOf(context).top,
                  enfant: _Enseigne(infos: d?.infos),
                ),
                if (snap.hasError)
                  Message(
                    illustration: const Icon(Icons.wifi_off_rounded, size: 48, color: fumee),
                    texte: '${snap.error}',
                    action: OutlinedButton(onPressed: recharger, child: const Text('Réessayer')),
                  )
                else if (d == null)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator(color: accent)),
                  )
                else ...[
                  ..._soirees(context, d.soirees),
                  if (d.infos.bars.isNotEmpty) ...[
                    const _Titre('Nos adresses'),
                    for (final bar in d.infos.bars) _Adresse(bar: bar),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _soirees(BuildContext context, List<Soiree> soirees) {
    final maintenant = DateTime.now();
    final ceSoir = soirees.where((s) => memeJour(s.debut, maintenant) || s.debut.isBefore(maintenant)).toList();
    final ensuite = soirees.where((s) => !ceSoir.contains(s)).take(3).toList();
    if (soirees.isEmpty) {
      return [
        Message(
          illustration: const ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            child: SizedBox(width: 96, height: 128, child: AfficheIllustree(graine: 3)),
          ),
          texte: 'Aucune soirée annoncée pour l\'instant.\nVotre table, elle, vous attend.',
          action: TextButton(onPressed: () => onglet.value = ongletReserver, child: const Text('Réserver une table')),
        ),
      ];
    }
    Widget billet(Soiree s) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Billet(soiree: s, onTap: () => ouvrirSoiree(context, s)),
    );
    return [
      if (ceSoir.isNotEmpty) ...[const _Titre('Ce soir'), ...ceSoir.map(billet)],
      if (ensuite.isNotEmpty) ...[const _Titre('Prochaines soirées'), ...ensuite.map(billet)],
      if (soirees.length > ceSoir.length + ensuite.length)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: () => onglet.value = ongletSoirees, child: const Text('Toutes les soirées')),
          ),
        ),
    ];
  }
}

/// Le nom du bar, posé sous le comptoir ; apparaît une fois les lampes allumées.
class _Enseigne extends StatelessWidget {
  const _Enseigne({required this.infos});
  final Infos? infos;

  @override
  Widget build(BuildContext context) {
    final i = infos;
    final lieu = [
      if (i != null && i.bars.length == 1 && i.bars.first.adresse != null) titre(i.bars.first.adresse!),
      i?.ville,
    ].nonNulls.join(', ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(i?.nom ?? ' ', style: titreStyle(46, poids: 650))),
          if (lieu.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(lieu, style: const TextStyle(color: fumee, fontSize: 15.5)),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => onglet.value = ongletReserver,
            icon: const Icon(Icons.event_seat_rounded),
            label: const Text('Réserver une table'),
          ),
        ],
      ),
    );
  }
}

class _Titre extends StatelessWidget {
  const _Titre(this.texte);
  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
    child: Semantics(header: true, child: Text(texte, style: titreStyle(26, italique: true, poids: 500))),
  );
}

class _Adresse extends StatelessWidget {
  const _Adresse({required this.bar});
  final Bar bar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 3),
          child: Icon(Icons.place_outlined, color: accent, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(bar.nom, style: titreStyle(20)),
              if (bar.adresse != null) Text(titre(bar.adresse!), style: const TextStyle(color: fumee, height: 1.4)),
              if (bar.telephone != null)
                SelectableText(bar.telephone!, style: const TextStyle(color: vanille, height: 1.6)),
            ],
          ),
        ),
      ],
    ),
  );
}
