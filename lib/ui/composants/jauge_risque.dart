import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../donnees/modeles/niveau_risque.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';

/// Jauge de risque : un arc segmenté, le score au centre.
///
/// L'arc est découpé en trois zones correspondant aux seuils du moteur
/// (0-29 faible, 30-69 suspect, 70-100 élevé) : l'utilisateur voit d'un coup
/// d'œil *où* se situe le score, pas seulement sa valeur.
class JaugeRisque extends StatelessWidget {
  final int score;
  final NiveauRisque niveau;
  final double taille;

  const JaugeRisque({
    super.key,
    required this.score,
    required this.niveau,
    this.taille = 190,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: score.clamp(0, 100).toDouble()),
      duration: const Duration(milliseconds: 750),
      curve: Curves.easeOutCubic,
      builder: (context, valeur, _) => SizedBox(
        width: taille,
        height: taille * 0.72,
        child: CustomPaint(
          painter: _PeintreJauge(valeur: valeur, couleur: niveau.couleur),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: taille * 0.13),
                Text(
                  '${valeur.round()}',
                  style: Typo.chiffre.copyWith(
                    fontSize: taille * 0.26,
                    color: niveau.couleur,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 2),
                Text('sur 100', style: Typo.micro),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PeintreJauge extends CustomPainter {
  final double valeur;
  final Color couleur;

  const _PeintreJauge({required this.valeur, required this.couleur});

  // Demi-cercle ouvert : de 160° à 20° (soit 200° d'amplitude).
  static const double _depart = math.pi * 0.89;
  static const double _amplitude = math.pi * 1.22;

  @override
  void paint(Canvas canvas, Size size) {
    final epaisseur = size.width * 0.075;
    final rayon = (size.width - epaisseur) / 2;
    final centre = Offset(size.width / 2, size.width / 2);
    final rect = Rect.fromCircle(center: centre, radius: rayon);

    // 1) Piste de fond, découpée aux seuils du moteur.
    final seuils = <double>[0, 0.30, 0.70, 1];
    final couleursZones = [
      Palette.sur.withValues(alpha: 0.18),
      Palette.suspect.withValues(alpha: 0.18),
      Palette.danger.withValues(alpha: 0.18),
    ];
    for (var i = 0; i < 3; i++) {
      final debut = _depart + _amplitude * seuils[i];
      // Un léger retrait entre les zones matérialise le seuil.
      final longueur = _amplitude * (seuils[i + 1] - seuils[i]) - 0.03;
      canvas.drawArc(
        rect,
        debut + 0.015,
        longueur,
        false,
        Paint()
          ..color = couleursZones[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = epaisseur
          ..strokeCap = StrokeCap.round,
      );
    }

    // 2) Arc de progression.
    if (valeur > 0) {
      canvas.drawArc(
        rect,
        _depart,
        _amplitude * (valeur / 100),
        false,
        Paint()
          ..color = couleur
          ..style = PaintingStyle.stroke
          ..strokeWidth = epaisseur
          ..strokeCap = StrokeCap.round,
      );
    }

    // 3) Pastille de tête, pour ancrer le regard sur la position exacte.
    final angle = _depart + _amplitude * (valeur / 100);
    final position = Offset(
      centre.dx + rayon * math.cos(angle),
      centre.dy + rayon * math.sin(angle),
    );
    canvas.drawCircle(position, epaisseur * 0.52, Paint()..color = Colors.white);
    canvas.drawCircle(position, epaisseur * 0.30, Paint()..color = couleur);
  }

  @override
  bool shouldRepaint(_PeintreJauge ancien) =>
      ancien.valeur != valeur || ancien.couleur != couleur;
}