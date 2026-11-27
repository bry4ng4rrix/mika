import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../api.dart';
import '../billet.dart';
import '../state.dart';
import '../theme.dart';

void ouvrirSoiree(BuildContext context, Soiree soiree) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SoireeEcran(soiree: soiree)));

/// Toutes les soirées à venir, groupées par mois.
class SoireesEcran extends StatelessWidget {
  const SoireesEcran({super.key});

  static final _mois = DateFormat('MMMM yyyy', 'fr');

  @override
  Widget build(BuildContext context) {
    final haut = MediaQuery.paddingOf(context).top;
    return ValueListenableBuilder(
      valueListenable: rechargement,
      builder: (context, _, _) => FutureBuilder(
        future: donnees,
        builder: (context, snap) {
          final soirees = snap.data?.soirees;
          final enTete = <Widget>[
            Semantics(header: true, child: Text('Soirées', style: titreStyle(42, poids: 650))),
            const SizedBox(height: 6),
            const Text('Concerts, DJ et soirées annoncés par le bar.', style: TextStyle(color: fumee, fontSize: 15.5)),
            const SizedBox(height: 8),
          ];
          final liste = <Widget>[];
          String? moisCourant;
          for (final s in soirees ?? const <Soiree>[]) {
            final m = majuscule(_mois.format(s.debut));
            if (m != moisCourant) {
              moisCourant = m;
              liste.add(
                Padding(
                  padding: const EdgeInsets.only(top: 20, bottom: 10),
                  child: Text(m, style: titreStyle(20, italique: true, poids: 500, couleur: fumee)),
                ),
              );
            }
            liste.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Billet(soiree: s, onTap: () => ouvrirSoiree(context, s)),
              ),
            );
          }
          return RefreshIndicator(
            color: accent,
            onRefresh: recharger,
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, haut + 24, 16, 120),
              children: [
                ...enTete,
                if (snap.hasError)
                  Message(
                    illustration: const Icon(Icons.wifi_off_rounded, size: 48, color: fumee),
                    texte: '${snap.error}',
                    action: OutlinedButton(onPressed: recharger, child: const Text('Réessayer')),
                  )
                else if (soirees == null)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator(color: accent)),
                  )
                else if (soirees.isEmpty)
                  Message(
                    illustration: const Icon(Icons.nightlife_rounded, size: 48, color: fumee),
                    texte: 'Aucune soirée annoncée pour l\'instant. Revenez bientôt, ou réservez une table.',
                    action: TextButton(
                      onPressed: () => onglet.value = ongletReserver,
                      child: const Text('Réserver une table'),
                    ),
                  )
                else
                  ...liste,
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Fiche d'une soirée : l'affiche en grand, la date, le lieu, le programme.
class SoireeEcran extends StatelessWidget {
  const SoireeEcran({super.key, required this.soiree});
  final Soiree soiree;

  @override
  Widget build(BuildContext context) {
    final s = soiree;
    final quand = '${majuscule(jour(s.debut))}, ${heure(s.debut)}${s.fin == null ? '' : ' à ${heure(s.fin!)}'}';
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: MediaQuery.sizeOf(context).height * .55,
            pinned: true,
            backgroundColor: nuit,
            leading: Padding(
              padding: const EdgeInsets.all(6),
              child: IconButton.filled(
                tooltip: 'Retour',
                style: IconButton.styleFrom(backgroundColor: nuit.withValues(alpha: .6), foregroundColor: vanille),
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'affiche-${s.id}',
                    child: Affiche(soiree: s),
                  ),
                  // Fondu vers la page : le titre se lit sur l'affiche sans bandeau.
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, nuit],
                        stops: [.55, 1],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            sliver: SliverList.list(
              children: [
                Semantics(header: true, child: Text(s.titre, style: titreStyle(36, poids: 650))),
                const SizedBox(height: 16),
                _Ligne(icone: Icons.schedule_rounded, texte: quand),
                _Ligne(
                  icone: Icons.place_outlined,
                  texte: s.bar.adresse == null ? s.bar.nom : '${s.bar.nom}\n${titre(s.bar.adresse!)}',
                ),
                if (s.description != null) ...[
                  const SizedBox(height: 20),
                  Text(s.description!, style: const TextStyle(fontSize: 16.5, height: 1.6)),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          onPressed: () => allerA(context, ongletReserver, pour: s),
          icon: const Icon(Icons.event_seat_rounded),
          label: const Text('Réserver pour cette soirée'),
        ),
      ),
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({required this.icone, required this.texte});
  final IconData icone;
  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, color: accent, size: 22),
        const SizedBox(width: 12),
        Expanded(child: Text(texte, style: const TextStyle(fontSize: 16, height: 1.4))),
      ],
    ),
  );
}
