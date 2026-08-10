import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/niveau_risque.dart';
import '../theme/app_colors.dart';

class ScoreGauge extends StatelessWidget {
  final int score;
  final NiveauRisque niveau;
  final double taille;

  const ScoreGauge({
    super.key,
    required this.score,
    required this.niveau,
    this.taille = 168,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: score / 100),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, valeur, _) {
        return SizedBox(
          width: taille,
          height: taille,
          child: CustomPaint(
            painter: _GaugePainter(valeur, niveau.couleur),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${(valeur * 100).round()}',
                    style: TextStyle(
                      fontSize: taille * 0.29,
                      fontWeight: FontWeight.w700,
                      color: niveau.couleur,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'sur 100',
                    style: TextStyle(
                      fontSize: taille * 0.08,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double valeur;
  final Color couleur;

  _GaugePainter(this.valeur, this.couleur);

  @override
  void paint(Canvas canvas, Size size) {
    const epaisseur = 14.0;
    final rect = Rect.fromLTWH(
      epaisseur / 2,
      epaisseur / 2,
      size.width - epaisseur,
      size.height - epaisseur,
    );
    const debut = math.pi * 0.75;
    const balayage = math.pi * 1.5;

    final fond = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = epaisseur
      ..strokeCap = StrokeCap.round;

    final avant = Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeWidth = epaisseur
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, debut, balayage, false, fond);
    canvas.drawArc(rect, debut, balayage * valeur.clamp(0.0, 1.0), false, avant);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) =>
      old.valeur != valeur || old.couleur != couleur;
}
