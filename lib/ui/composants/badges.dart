import 'package:flutter/material.dart';

import '../../donnees/modeles/niveau_risque.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';

/// Pastille de verdict : icône + niveau, sur fond voilé de la même teinte.
class BadgeVerdict extends StatelessWidget {
  final NiveauRisque niveau;
  final bool compact;

  const BadgeVerdict({super.key, required this.niveau, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: compact ? 6 : 10,
      ),
      decoration: BoxDecoration(
        // En version compacte, la pastille est posée sur une carte blanche et
        // doit accrocher l'œil : elle prend le fond voilé du niveau. En version
        // pleine, elle est posée sur un panneau déjà teinté (l'écran de
        // verdict) et c'est le blanc qui la détache.
        color: compact ? niveau.couleurVoilee : Palette.surface,
        borderRadius: BorderRadius.circular(compact ? 8 : 30),
        border: Border.all(color: niveau.couleurLisere),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(niveau.icone, size: compact ? 14 : 18, color: niveau.couleur),
          SizedBox(width: compact ? 6 : 9),
          Text(
            compact ? niveau.libelleCourt : niveau.libelle,
            // Le ton profond, pas l'aplat : l'ambre du niveau « suspect » est
            // illisible en texte, sa version foncée passe le contraste 4.5:1.
            style: TextStyle(
              fontSize: compact ? 12 : 13.5,
              fontWeight: FontWeight.w800,
              letterSpacing: compact ? 0.2 : 0.8,
              color: niveau.couleurProfonde,
            ),
          ),
        ],
      ),
    );
  }
}

/// Petite étiquette neutre (catégorie, canal, type de cible).
class Etiquette extends StatelessWidget {
  final String texte;
  final IconData? icone;
  final Color? couleur;

  const Etiquette({super.key, required this.texte, this.icone, this.couleur});

  @override
  Widget build(BuildContext context) {
    final teinte = couleur ?? Palette.texteDoux;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Palette.surfaceCreuse,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 13, color: teinte),
            const SizedBox(width: 6),
          ],
          Text(
            texte,
            style: Typo.micro.copyWith(
              color: teinte,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bandeau d'information contextuel (conseil, avertissement, confidentialité).
class Bandeau extends StatelessWidget {
  final IconData icone;
  final String texte;
  final Color couleur;
  final Color fond;

  const Bandeau({
    super.key,
    required this.icone,
    required this.texte,
    this.couleur = Palette.accentSombre,
    this.fond = Palette.accentVoile,
  });

  const Bandeau.avertissement({super.key, required this.texte})
      : icone = Icons.warning_amber_rounded,
        couleur = Palette.suspect,
        fond = Palette.suspectVoile;

  const Bandeau.confidentialite({super.key, required this.texte})
      : icone = Icons.lock_outline_rounded,
        couleur = Palette.sur,
        fond = Palette.surVoile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: couleur.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 19, color: couleur),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              texte,
              style: Typo.petit.copyWith(color: Palette.texte, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}