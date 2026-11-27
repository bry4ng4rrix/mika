import 'package:flutter/material.dart';

import '../api.dart';
import '../illustrations.dart';
import '../state.dart';
import '../theme.dart';

/// Même règle que l'API (`PHONE_PATTERN`).
final telephoneValide = RegExp(r'^\+?[0-9 ().-]{6,30}$');

/// Créneaux proposés : la soirée, de 16 h à 23 h 30.
const _premierCreneau = 16 * 60, _dernierCreneau = 23 * 60 + 30;
const _maxPersonnes = 50, _verres = 10;

class ReserverEcran extends StatefulWidget {
  const ReserverEcran({super.key});
  @override
  State<ReserverEcran> createState() => _ReserverEcranState();
}

class _ReserverEcranState extends State<ReserverEcran> {
  final _form = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _telephone = TextEditingController();
  final _note = TextEditingController();
  int? _barId;
  DateTime? _jour;
  TimeOfDay? _heure;
  int _personnes = 2;
  bool _envoi = false;

  @override
  void initState() {
    super.initState();
    soireeChoisie.addListener(_reprendreSoiree);
    _reprendreSoiree();
  }

  @override
  void dispose() {
    soireeChoisie.removeListener(_reprendreSoiree);
    _nom.dispose();
    _telephone.dispose();
    _note.dispose();
    super.dispose();
  }

  void _reprendreSoiree() {
    final s = soireeChoisie.value;
    if (s == null) return setState(() {});
    setState(() {
      _barId = s.bar.id;
      _jour = DateUtils.dateOnly(s.debut);
      _heure = TimeOfDay.fromDateTime(s.debut);
    });
  }

  DateTime _a(DateTime jour, TimeOfDay t) => DateTime(jour.year, jour.month, jour.day, t.hour, t.minute);

  List<TimeOfDay> _creneaux() {
    final liste = [
      for (var m = _premierCreneau; m <= _dernierCreneau; m += 30) TimeOfDay(hour: m ~/ 60, minute: m % 60),
    ];
    final s = soireeChoisie.value;
    if (s != null && _jour != null && memeJour(s.debut, _jour!)) {
      final t = TimeOfDay.fromDateTime(s.debut);
      if (!liste.contains(t)) liste.add(t);
    }
    return liste..sort((a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
  }

  bool _passe(TimeOfDay t) => _jour != null && !_a(_jour!, t).isAfter(DateTime.now());

  void _dire(String texte) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texte)));

  Future<void> _envoyer(List<Bar> bars) async {
    if (!_form.currentState!.validate()) return;
    final barId = bars.length == 1 ? bars.first.id : _barId;
    if (barId == null || _jour == null || _heure == null) {
      return _dire('Choisissez le bar, le jour et l\'heure.');
    }
    final date = _a(_jour!, _heure!);
    if (!date.isAfter(DateTime.now())) return _dire('Cette heure est passée : choisissez-en une autre.');
    final soiree = soireeChoisie.value;
    final telephone = _telephone.text.trim();
    setState(() => _envoi = true);
    try {
      final r = await reserver(
        barId: barId,
        soireeId: soiree != null && soiree.bar.id == barId ? soiree.id : null,
        nom: _nom.text.trim(),
        telephone: telephone,
        personnes: _personnes,
        date: date,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      );
      if (!mounted) return;
      soireeChoisie.value = null;
      _note.clear();
      setState(() => _heure = null);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => ConfirmationEcran(reservation: r, telephone: telephone),
        ),
      );
    } on ApiError catch (e) {
      if (mounted) _dire('$e');
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final haut = MediaQuery.paddingOf(context).top;
    return ValueListenableBuilder(
      valueListenable: rechargement,
      builder: (context, _, _) => FutureBuilder(
        future: donnees,
        builder: (context, snap) {
          final bars = snap.data?.infos.bars;
          return Form(
            key: _form,
            child: ListView(
              padding: EdgeInsets.fromLTRB(20, haut + 24, 20, 130),
              children: [
                Semantics(header: true, child: Text('Réserver une table', style: titreStyle(40, poids: 650))),
                const SizedBox(height: 6),
                const Text('Le bar vous rappelle pour confirmer.', style: TextStyle(color: fumee, fontSize: 15.5)),
                if (snap.hasError)
                  Message(
                    illustration: const Icon(Icons.wifi_off_rounded, size: 48, color: fumee),
                    texte: '${snap.error}',
                    action: OutlinedButton(onPressed: recharger, child: const Text('Réessayer')),
                  )
                else if (bars == null)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator(color: accent)),
                  )
                else if (bars.isEmpty)
                  const Message(
                    illustration: Icon(Icons.event_busy_rounded, size: 48, color: fumee),
                    texte: 'Les réservations ne sont pas encore ouvertes.',
                  )
                else
                  ..._champs(bars),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _champs(List<Bar> bars) {
    final soiree = soireeChoisie.value;
    final aujourdhui = DateUtils.dateOnly(DateTime.now());
    return [
      if (soiree != null) ...[
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: InputChip(
            avatar: const Icon(Icons.nightlife_rounded, color: accent, size: 18),
            label: Text('Pour : ${soiree.titre}'),
            backgroundColor: velours,
            side: const BorderSide(color: accent),
            deleteButtonTooltipMessage: 'Réserver sans cette soirée',
            onDeleted: () => soireeChoisie.value = null,
          ),
        ),
      ],
      if (bars.length > 1) ...[
        const _Etape('Où'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final bar in bars)
              _Choix(
                label: bar.nom,
                choisi: _barId == bar.id,
                onTap: () {
                  setState(() => _barId = bar.id);
                  // Une soirée appartient à un seul bar.
                  if (soiree != null && soiree.bar.id != bar.id) soireeChoisie.value = null;
                },
              ),
          ],
        ),
      ],
      const _Etape('Quel jour'),
      SizedBox(
        height: 86,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 30,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final j = aujourdhui.add(Duration(days: i));
            return _PastilleJour(
              jour: j,
              choisi: _jour != null && memeJour(_jour!, j),
              onTap: () => setState(() {
                _jour = j;
                if (_heure != null && _passe(_heure!)) _heure = null;
              }),
            );
          },
        ),
      ),
      const _Etape('À quelle heure'),
      if (_jour == null)
        const Text('Choisissez d\'abord le jour.', style: TextStyle(color: fumee))
      else
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in _creneaux())
              _Choix(
                label: heure(_a(_jour!, t)),
                choisi: _heure == t,
                onTap: _passe(t) ? null : () => setState(() => _heure = t),
              ),
          ],
        ),
      const _Etape('Combien serez-vous'),
      _Convives(valeur: _personnes, onChanged: (n) => setState(() => _personnes = n)),
      const _Etape('Vos coordonnées'),
      TextFormField(
        controller: _nom,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.name],
        decoration: const InputDecoration(labelText: 'Nom'),
        validator: (v) => (v ?? '').trim().length < 2 ? 'Indiquez votre nom.' : null,
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _telephone,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.telephoneNumber],
        decoration: const InputDecoration(labelText: 'Téléphone', helperText: 'Le bar vous appelle à ce numéro.'),
        validator: (v) => telephoneValide.hasMatch((v ?? '').trim()) ? null : 'Numéro invalide, ex. 034 12 345 67.',
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _note,
        maxLines: 3,
        maxLength: 500,
        decoration: const InputDecoration(labelText: 'Précision (facultatif)', hintText: 'Anniversaire, terrasse...'),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _envoi ? null : () => _envoyer(bars),
        child: _envoi
            ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: nuit))
            : const Text('Envoyer la demande'),
      ),
    ];
  }
}

class _Etape extends StatelessWidget {
  const _Etape(this.texte);
  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 26, bottom: 12),
    child: Semantics(header: true, child: Text(texte, style: titreStyle(21, italique: true, poids: 500))),
  );
}

/// Pastille de choix (bar, heure). Désactivée : heure déjà passée.
class _Choix extends StatelessWidget {
  const _Choix({required this.label, required this.choisi, required this.onTap});
  final String label;
  final bool choisi;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final actif = onTap != null;
    return Semantics(
      button: true,
      selected: choisi,
      enabled: actif,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: calme(context) ? Duration.zero : court,
          constraints: const BoxConstraints(minWidth: 64),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          decoration: BoxDecoration(
            color: choisi ? accent : velours,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: choisi ? accent : filet),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: choisi ? nuit : (actif ? vanille : fumee.withValues(alpha: .45)),
              fontWeight: choisi ? FontWeight.w700 : FontWeight.w500,
              decoration: actif ? null : TextDecoration.lineThrough,
            ),
          ),
        ),
      ),
    );
  }
}

class _PastilleJour extends StatelessWidget {
  const _PastilleJour({required this.jour, required this.choisi, required this.onTap});
  final DateTime jour;
  final bool choisi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final encre = choisi ? nuit : vanille;
    return Semantics(
      button: true,
      selected: choisi,
      label: majuscule(
        jour == DateUtils.dateOnly(DateTime.now()) ? 'aujourd\'hui' : '${jourCourt(jour)} ${jour.day} ${mois(jour)}',
      ),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: calme(context) ? Duration.zero : court,
          width: 60,
          decoration: BoxDecoration(
            color: choisi ? accent : velours,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: choisi ? accent : filet),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(jourCourt(jour), style: TextStyle(color: choisi ? nuit : fumee, fontSize: 13)),
              Text('${jour.day}', style: titreStyle(24, poids: 650, couleur: encre)),
              Text(mois(jour), style: titreStyle(12.5, italique: true, couleur: encre)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nombre de personnes : boutons − / +, ou un verre touché directement (un verre par personne).
class _Convives extends StatelessWidget {
  const _Convives({required this.valeur, required this.onChanged});
  final int valeur;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            IconButton.outlined(
              tooltip: 'Une personne de moins',
              onPressed: valeur > 1 ? () => onChanged(valeur - 1) : null,
              icon: const Icon(Icons.remove_rounded),
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                label: '$valeur personne${valeur > 1 ? 's' : ''}',
                excludeSemantics: true,
                child: Column(
                  children: [
                    AnimatedSwitcher(
                      duration: calme(context) ? Duration.zero : court,
                      transitionBuilder: (enfant, anim) => ScaleTransition(
                        scale: Tween(begin: .7, end: 1.0).animate(anim),
                        child: FadeTransition(opacity: anim, child: enfant),
                      ),
                      child: Text(
                        '$valeur',
                        key: ValueKey(valeur),
                        style: titreStyle(46, poids: 700, couleur: accent),
                      ),
                    ),
                    Text(valeur > 1 ? 'personnes' : 'personne', style: const TextStyle(color: fumee)),
                  ],
                ),
              ),
            ),
            IconButton.outlined(
              tooltip: 'Une personne de plus',
              onPressed: valeur < _maxPersonnes ? () => onChanged(valeur + 1) : null,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _verres; i++)
              InkWell(
                onTap: () => onChanged(i + 1),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
                  child: ExcludeSemantics(child: VerreConvive(plein: i < valeur)),
                ),
              ),
            if (valeur > _verres)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Text('+${valeur - _verres}', style: titreStyle(18, couleur: accent)),
              ),
          ],
        ),
      ],
    );
  }
}

/// Réponse à l'envoi : les verres trinquent, puis le récapitulatif.
class ConfirmationEcran extends StatelessWidget {
  const ConfirmationEcran({super.key, required this.reservation, required this.telephone});
  final Reservation reservation;
  final String telephone;

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  const Trinquer(taille: 200),
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text('Demande envoyée', textAlign: TextAlign.center, style: titreStyle(38, poids: 650)),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${r.bar.nom} vous appelle au $telephone pour confirmer votre table.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: fumee, fontSize: 16, height: 1.45),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: velours,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: filet),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${majuscule(jour(r.date))}, ${heure(r.date)}', style: titreStyle(22)),
                        const SizedBox(height: 6),
                        Text(
                          '${r.personnes} personne${r.personnes > 1 ? 's' : ''}, au nom de ${r.nom}',
                          style: const TextStyle(fontSize: 15.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: () => allerA(context, ongletAccueil),
                    child: const Text('Retour à l\'accueil'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
