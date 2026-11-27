/// Une soirée présentée comme un billet d'entrée : l'affiche et le titre, puis le talon daté.
library;

import 'package:flutter/material.dart';

import 'api.dart';
import 'illustrations.dart';
import 'theme.dart';

/// Affiche de la soirée ; l'illustration de secours reste dessous tant que l'image charge.
class Affiche extends StatelessWidget {
  const Affiche({super.key, required this.soiree});
  final Soiree soiree;

  @override
  Widget build(BuildContext context) {
    final url = soiree.affiche;
    return Stack(
      fit: StackFit.expand,
      children: [
        AfficheIllustree(graine: soiree.id),
        if (url != null)
          Image.network(
            url,
            fit: BoxFit.cover,
            semanticLabel: 'Affiche : ${soiree.titre}',
            frameBuilder: (_, image, frame, deja) =>
                deja ? image : AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: moyen, child: image),
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
      ],
    );
  }
}

class Billet extends StatelessWidget {
  const Billet({super.key, required this.soiree, required this.onTap});
  final Soiree soiree;
  final VoidCallback onTap;

  static const talon = 86.0;

  @override
  Widget build(BuildContext context) {
    final d = soiree.debut;
    final ceSoir = memeJour(d, DateTime.now());
    return Semantics(
      button: true,
      label: '${soiree.titre}, ${jour(d)} à ${heure(d)}, ${soiree.bar.nom}',
      excludeSemantics: true,
      child: ClipPath(
        clipper: const _Encoches(talon),
        child: Material(
          color: velours,
          child: InkWell(
            onTap: onTap,
            splashColor: accent.withValues(alpha: .12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Hero(
                            tag: 'affiche-${soiree.id}',
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(width: 70, height: 94, child: Affiche(soiree: soiree)),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (ceSoir) const _CeSoir(),
                                Text(soiree.titre, style: titreStyle(20), maxLines: 2, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 6),
                                Text(soiree.bar.nom, style: const TextStyle(color: fumee, fontSize: 13.5)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const CustomPaint(size: Size(1, double.infinity), painter: _Pointilles()),
                  SizedBox(
                    width: talon,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(jourCourt(d), style: titreStyle(14, italique: true, couleur: fumee)),
                        Text('${d.day}', style: titreStyle(38, poids: 700, couleur: accent)),
                        Text(mois(d), style: titreStyle(14, italique: true)),
                        const SizedBox(height: 4),
                        Text(heure(d), style: const TextStyle(color: fumee, fontSize: 12.5)),
                      ],
                    ),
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

class _CeSoir extends StatelessWidget {
  const _CeSoir();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(color: accent, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text('ce soir', style: titreStyle(14, italique: true, couleur: accent)),
      ],
    ),
  );
}

/// Bord du billet : coins arrondis et deux encoches demi-rondes de part et d'autre du talon.
class _Encoches extends CustomClipper<Path> {
  const _Encoches(this.talon);
  final double talon;

  @override
  Path getClip(Size size) {
    final x = size.width - talon;
    final carte = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    final trous = Path()
      ..addOval(Rect.fromCircle(center: Offset(x, 0), radius: 9))
      ..addOval(Rect.fromCircle(center: Offset(x, size.height), radius: 9));
    return Path.combine(PathOperation.difference, carte, trous);
  }

  @override
  bool shouldReclip(_Encoches old) => old.talon != talon;
}

class _Pointilles extends CustomPainter {
  const _Pointilles();

  @override
  void paint(Canvas canvas, Size size) {
    final trait = Paint()
      ..color = filet
      ..strokeWidth = 1.4;
    for (var y = 14.0; y < size.height - 14; y += 8) {
      canvas.drawLine(Offset(0, y), Offset(0, y + 4), trait);
    }
  }

  @override
  bool shouldRepaint(_Pointilles old) => false;
}
