import 'package:flutter/material.dart';
import '../models/niveau_risque.dart';

class VerdictBadge extends StatelessWidget {
  final NiveauRisque niveau;
  final bool compact;

  const VerdictBadge({super.key, required this.niveau, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 5 : 8,
      ),
      decoration: BoxDecoration(
        color: niveau.couleurFond,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: niveau.couleur.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(niveau.icone, size: compact ? 14 : 18, color: niveau.couleur),
          const SizedBox(width: 6),
          Text(
            compact ? niveau.libelleCourt : niveau.libelle,
            style: TextStyle(
              color: niveau.couleur,
              fontSize: compact ? 12 : 13.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
