/// Illustrations dessinées (CustomPainter) : légères, nettes à toutes les tailles, dans la palette.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

const _mur = Color(0xFF161616);
const _bouteille = Color(0xFF1E1E1E);
const _abatJour = Color(0xFF2A2A2A);
const _bois = Color(0xFF1C1A18);
const _ampoule = Color(0xFFFFE2A8);

// --------------------------------------------------------------------- //
// Scène du comptoir : le moment fort de l'accueil
// --------------------------------------------------------------------- //

/// Trois suspensions s'allument l'une après l'autre (avec un léger grésillement), éclairent
/// les bouteilles et le comptoir, puis se balancent doucement. [enfant] (le nom du bar) apparaît
/// une fois la lumière faite. Sans animation si l'appareil le demande.
class SceneComptoir extends StatefulWidget {
  const SceneComptoir({super.key, this.hauteur = 300, this.enfant});
  final double hauteur;
  final Widget? enfant;

  @override
  State<SceneComptoir> createState() => _SceneComptoirState();
}

class _SceneComptoirState extends State<SceneComptoir> with TickerProviderStateMixin {
  late final _allumage = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));
  late final _balancement = AnimationController(vsync: this, duration: const Duration(seconds: 7));
  late final _apparition = CurvedAnimation(
    parent: _allumage,
    curve: const Interval(.62, 1, curve: Curves.easeOutCubic),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (calme(context)) {
      _allumage.value = 1;
      _balancement.stop();
    } else {
      if (!_allumage.isCompleted && !_allumage.isAnimating) _allumage.forward();
      if (!_balancement.isAnimating) _balancement.repeat();
    }
  }

  @override
  void dispose() {
    _apparition.dispose();
    _allumage.dispose();
    _balancement.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Décor : ignoré par les lecteurs d'écran.
        ExcludeSemantics(
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.fromHeight(widget.hauteur),
              painter: _ComptoirPainter(_allumage, _balancement),
            ),
          ),
        ),
        if (widget.enfant != null)
          FadeTransition(
            opacity: _apparition,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, .18), end: Offset.zero).animate(_apparition),
              child: widget.enfant,
            ),
          ),
      ],
    );
  }
}

class _Lampe {
  const _Lampe(this.x, this.corde, this.allumeA, this.phase);
  final double x, corde; // fractions de la largeur et de la hauteur
  final int allumeA; // ms après l'ouverture
  final double phase;
}

const _lampes = [_Lampe(.2, .30, 260, 0), _Lampe(.5, .40, 620, 2.1), _Lampe(.8, .26, 980, 4.0)];

/// Bouteilles de l'étagère : (largeur, hauteur) en px, toujours les mêmes d'un dessin à l'autre.
final _bouteilles = () {
  final aleatoire = math.Random(7);
  return [for (var i = 0; i < 40; i++) (10 + aleatoire.nextDouble() * 9, 26 + aleatoire.nextDouble() * 22)];
}();

class _ComptoirPainter extends CustomPainter {
  _ComptoirPainter(this.allumage, this.balancement) : super(repaint: Listenable.merge([allumage, balancement]));
  final Animation<double> allumage, balancement;

  /// Intensité d'une lampe : éteinte, deux grésillements, puis allumée.
  double _intensite(_Lampe l) {
    final t = allumage.value * 1900 - l.allumeA;
    if (t < 0) return 0;
    if (t < 70) return .9;
    if (t < 150) return .12;
    if (t < 210) return .75;
    if (t < 270) return .35;
    return math.min(1, .35 + (t - 270) / 180);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final intensites = [for (final l in _lampes) _intensite(l)];
    final moyenne = intensites.reduce((a, b) => a + b) / intensites.length;
    final comptoir = h * .87;

    // Mur.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_mur, nuit],
        ).createShader(Offset.zero & size),
    );

    // Étagères et bouteilles, éclairées par les lampes proches.
    for (final (rang, y) in [(0, h * .55), (1, h * .73)]) {
      var x = w * .05 + rang * 9;
      var i = rang * 20;
      while (x < w * .95 && i < _bouteilles.length) {
        final (bw, bh) = _bouteilles[i++];
        final hauteur = bh * (rang == 0 ? 1 : .8);
        var lumiere = 0.0;
        for (var k = 0; k < _lampes.length; k++) {
          final d = ((x + bw / 2) - _lampes[k].x * w).abs() / (w * .22);
          lumiere += intensites[k] * math.max(0, 1 - d * d);
        }
        lumiere = lumiere.clamp(0, 1);
        final corps = RRect.fromRectAndRadius(Rect.fromLTWH(x, y - hauteur, bw, hauteur), const Radius.circular(3));
        final col = Rect.fromLTWH(x + bw * .34, y - hauteur - hauteur * .34, bw * .32, hauteur * .36);
        final teinte = Color.lerp(_bouteille, const Color(0xFF5A3428), lumiere * .7)!;
        canvas.drawRRect(corps, Paint()..color = teinte);
        canvas.drawRect(col, Paint()..color = teinte);
        // Reflet vertical : la lumière accroche le verre.
        canvas.drawLine(
          Offset(x + 2.5, y - hauteur + 4),
          Offset(x + 2.5, y - 4),
          Paint()
            ..color = lumiere.withValues(alpha: .55 * lumiere)
            ..strokeWidth = 1.4,
        );
        x += bw + 5;
      }
      canvas.drawRect(Rect.fromLTWH(0, y, w, 3), Paint()..color = _abatJour);
      canvas.drawRect(Rect.fromLTWH(0, y, w, 1), Paint()..color = lumiere.withValues(alpha: .25 * moyenne));
    }

    // Lampes : halo additif, cône de lumière, abat-jour, ampoule.
    for (var k = 0; k < _lampes.length; k++) {
      final l = _lampes[k], intensite = intensites[k];
      final longueur = l.corde * h;
      final angle = math.sin(balancement.value * 2 * math.pi + l.phase) * .045;
      canvas.save();
      canvas.translate(l.x * w, 0);
      canvas.rotate(angle);
      final ampoule = Offset(0, longueur + 10);
      canvas.drawCircle(
        ampoule,
        150,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = RadialGradient(
            colors: [
              lumiere.withValues(alpha: .42 * intensite),
              lumiere.withValues(alpha: .10 * intensite),
              Colors.transparent,
            ],
            stops: const [0, .45, 1],
          ).createShader(Rect.fromCircle(center: ampoule, radius: 150)),
      );
      final cone = Path()
        ..moveTo(-22, longueur + 6)
        ..lineTo(22, longueur + 6)
        ..lineTo(95, comptoir - 0)
        ..lineTo(-95, comptoir - 0)
        ..close();
      canvas.drawPath(
        cone,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              lumiere.withValues(alpha: .20 * intensite),
              lumiere.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTRB(-95, longueur, 95, comptoir)),
      );
      canvas.drawLine(
        Offset.zero,
        Offset(0, longueur - 15),
        Paint()
          ..color = const Color(0xFF3A3A3A)
          ..strokeWidth = 1.5,
      );
      final abatJour = Path()
        ..moveTo(-8, longueur - 16)
        ..lineTo(8, longueur - 16)
        ..quadraticBezierTo(24, longueur - 8, 25, longueur + 6)
        ..lineTo(-25, longueur + 6)
        ..quadraticBezierTo(-24, longueur - 8, -8, longueur - 16)
        ..close();
      canvas.drawPath(abatJour, Paint()..color = _abatJour);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, longueur + 6), width: 50, height: 7),
        Paint()..color = Color.lerp(_abatJour, lumiere, intensite)!,
      );
      canvas.drawCircle(ampoule, 6, Paint()..color = Color.lerp(const Color(0xFF4A4A4A), _ampoule, intensite)!);
      canvas.restore();
    }

    // Comptoir en bois, avec son liseré de lumière.
    final bois = Rect.fromLTRB(0, comptoir, w, h);
    canvas.drawRect(
      bois,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_bois, nuit],
        ).createShader(bois),
    );
    canvas.drawRect(Rect.fromLTWH(0, comptoir, w, 2), Paint()..color = lumiere.withValues(alpha: .15 + .45 * moyenne));

    // Deux verres posés sur le comptoir.
    _coupe(canvas, Offset(w * .36, comptoir), 1, moyenne);
    _tumbler(canvas, Offset(w * .63, comptoir), moyenne);
  }

  @override
  bool shouldRepaint(_ComptoirPainter old) => false;
}

void _coupe(Canvas canvas, Offset pied, double echelle, double lumiere) {
  final s = echelle;
  final contour = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..color = vanille.withValues(alpha: .35 + .3 * lumiere);
  final liquide = Path()
    ..moveTo(pied.dx - 15 * s, pied.dy - 34 * s)
    ..quadraticBezierTo(pied.dx, pied.dy - 20 * s, pied.dx + 15 * s, pied.dy - 34 * s)
    ..close();
  canvas.drawPath(liquide, Paint()..color = lumiere.withValues(alpha: .55 + .35 * lumiere));
  final verre = Path()
    ..moveTo(pied.dx - 17 * s, pied.dy - 36 * s)
    ..quadraticBezierTo(pied.dx, pied.dy - 16 * s, pied.dx + 17 * s, pied.dy - 36 * s)
    ..moveTo(pied.dx, pied.dy - 24 * s)
    ..lineTo(pied.dx, pied.dy - 2)
    ..moveTo(pied.dx - 8 * s, pied.dy - 1)
    ..lineTo(pied.dx + 8 * s, pied.dy - 1);
  canvas.drawPath(verre, contour);
}

void _tumbler(Canvas canvas, Offset pied, double lumiere) {
  final verre = Rect.fromLTRB(pied.dx - 10, pied.dy - 26, pied.dx + 10, pied.dy - 1);
  canvas.drawRect(
    Rect.fromLTRB(verre.left + 1, verre.top + 9, verre.right - 1, verre.bottom),
    Paint()..color = lumiere.withValues(alpha: .45 + .3 * lumiere),
  );
  canvas.drawRect(
    verre,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = vanille.withValues(alpha: .35 + .3 * lumiere),
  );
  // Glaçon.
  canvas.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTWH(verre.left + 4, verre.top + 7, 8, 7), const Radius.circular(2)),
    Paint()..color = vanille.withValues(alpha: .35),
  );
}

// --------------------------------------------------------------------- //
// Verre : un par personne dans le choix du nombre de convives
// --------------------------------------------------------------------- //

/// Verre vide ou rempli ; le remplissage monte ou descend quand la valeur change.
class VerreConvive extends StatelessWidget {
  const VerreConvive({super.key, required this.plein});
  final bool plein;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: plein ? 1 : 0),
      duration: calme(context) ? Duration.zero : moyen,
      curve: Curves.easeOutBack,
      builder: (_, niveau, _) => CustomPaint(size: const Size(20, 30), painter: _VerrePainter(niveau)),
    );
  }
}

class _VerrePainter extends CustomPainter {
  _VerrePainter(this.niveau);
  final double niveau;

  @override
  void paint(Canvas canvas, Size size) {
    final verre = Path()
      ..moveTo(1, 1)
      ..lineTo(size.width - 1, 1)
      ..lineTo(size.width - 3, size.height - 1)
      ..lineTo(3, size.height - 1)
      ..close();
    canvas.save();
    canvas.clipPath(verre);
    final haut = size.height - (size.height - 6) * niveau.clamp(0, 1.1);
    canvas.drawRect(Rect.fromLTRB(0, haut, size.width, size.height), Paint()..color = lumiere);
    canvas.restore();
    canvas.drawPath(
      verre,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round
        ..color = niveau > .5 ? lumiere : fumee.withValues(alpha: .6),
    );
  }

  @override
  bool shouldRepaint(_VerrePainter old) => old.niveau != niveau;
}

// --------------------------------------------------------------------- //
// Trinquer : réponse à l'envoi d'une réservation
// --------------------------------------------------------------------- //

/// Deux verres se rapprochent et trinquent ; une étincelle marque le choc.
class Trinquer extends StatefulWidget {
  const Trinquer({super.key, this.taille = 180});
  final double taille;

  @override
  State<Trinquer> createState() => _TrinquerState();
}

class _TrinquerState extends State<Trinquer> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (calme(context)) {
      _anim.value = 1;
    } else if (!_anim.isAnimating && !_anim.isCompleted) {
      _anim.forward();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(widget.taille), painter: _TrinquerPainter(_anim)),
  );
}

class _TrinquerPainter extends CustomPainter {
  _TrinquerPainter(this.t) : super(repaint: t);
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    // 0 → .55 : approche ; .55 → .7 : léger rebond ; ensuite immobiles.
    final approche = Curves.easeInCubic.transform((v / .55).clamp(0, 1));
    final rebond = v < .55 ? 0.0 : math.sin(((v - .55) / .25).clamp(0, 1) * math.pi) * .25;
    final ecart = size.width * (.30 - .17 * approche + .05 * rebond);
    final inclinaison = .32 * approche - .12 * rebond;
    final centre = Offset(size.width / 2, size.height * .62);

    canvas.drawCircle(
      centre.translate(0, -size.height * .12),
      size.width * .5,
      Paint()
        ..shader = RadialGradient(
          colors: [
            lumiere.withValues(alpha: .22 * approche),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: centre, radius: size.width * .5)),
    );

    for (final cote in [-1, 1]) {
      canvas.save();
      canvas.translate(centre.dx + cote * ecart, centre.dy);
      canvas.rotate(cote * -inclinaison);
      _flute(canvas, size.width * .11, size.height * .5, cote == -1 ? lumiere : lumiere);
      canvas.restore();
    }

    // Étincelle au choc.
    if (v > .5) {
      final e = ((v - .5) / .4).clamp(0.0, 1.0);
      final choc = Offset(size.width / 2, centre.dy - size.height * .40);
      final trait = Paint()
        ..color = lumiere.withValues(alpha: 1 - e)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 6; i++) {
        final a = -math.pi / 2 + (i - 2.5) * .42;
        final direction = Offset(math.cos(a), math.sin(a));
        canvas.drawLine(choc + direction * (8 + 14 * e), choc + direction * (16 + 26 * e), trait);
      }
    }
  }

  void _flute(Canvas canvas, double largeur, double hauteur, Color boisson) {
    final coupe = Path()
      ..moveTo(-largeur, -hauteur)
      ..lineTo(largeur, -hauteur)
      ..quadraticBezierTo(largeur * .9, -hauteur * .42, 0, -hauteur * .36)
      ..quadraticBezierTo(-largeur * .9, -hauteur * .42, -largeur, -hauteur)
      ..close();
    canvas.save();
    canvas.clipPath(coupe);
    canvas.drawRect(
      Rect.fromLTRB(-largeur, -hauteur * .82, largeur, 0),
      Paint()..color = boisson.withValues(alpha: .85),
    );
    canvas.restore();
    final contour = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..color = vanille;
    canvas.drawPath(coupe, contour);
    canvas.drawLine(Offset(0, -hauteur * .36), const Offset(0, -4), contour);
    canvas.drawLine(Offset(-largeur * .7, -2), Offset(largeur * .7, -2), contour);
  }

  @override
  bool shouldRepaint(_TrinquerPainter old) => false;
}

// --------------------------------------------------------------------- //
// Affiche de secours : soirée annoncée sans image
// --------------------------------------------------------------------- //

/// Projecteur et coupe, sur un fond qui varie d'une soirée à l'autre.
class AfficheIllustree extends StatelessWidget {
  const AfficheIllustree({super.key, required this.graine});
  final int graine;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(painter: _AffichePainter(graine), child: const SizedBox.expand()),
  );
}

class _AffichePainter extends CustomPainter {
  _AffichePainter(this.graine);
  final int graine;

  @override
  void paint(Canvas canvas, Size size) {
    final lumiere = graine.isEven ? lumiere : lumiere;
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = velours);
    canvas.drawCircle(
      Offset(size.width * (graine % 3 == 0 ? .3 : .7), size.height * .25),
      size.longestSide * .8,
      Paint()
        ..shader = RadialGradient(colors: [lumiere.withValues(alpha: .55), lumiere.withValues(alpha: 0)]).createShader(
          Rect.fromCircle(center: Offset(size.width * .5, size.height * .25), radius: size.longestSide * .8),
        ),
    );
    // Sillons de disque : la musique de la soirée.
    final sillon = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = vanille.withValues(alpha: .10);
    final centre = Offset(size.width * .5, size.height * 1.05);
    for (var r = size.width * .35; r < size.longestSide * 1.2; r += 7) {
      canvas.drawCircle(centre, r, sillon);
    }
    _coupe(canvas, Offset(size.width * .5, size.height * .86), math.min(size.width / 60, 2.6), 1);
  }

  @override
  bool shouldRepaint(_AffichePainter old) => old.graine != graine;
}
