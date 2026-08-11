import 'package:flutter/material.dart';

import '../../donnees/modeles/verdict.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';

/// Un indice du verdict, dépliable.
///
/// Replié : le libellé et le poids en points. Déplié : l'explication de fond.
/// C'est le composant qui tient la promesse « aucune décision en boîte noire ».
class TuileIndice extends StatefulWidget {
  final Indice indice;

  /// Couleur de la pastille : l'aplat du niveau de risque.
  final Color accent;

  /// Couleur du poids en points. Distincte de [accent] parce qu'un aplat de
  /// signal — l'ambre surtout — n'est pas lisible en texte sur fond blanc.
  final Color accentTexte;

  final bool dernier;

  const TuileIndice({
    super.key,
    required this.indice,
    required this.accent,
    required this.accentTexte,
    this.dernier = false,
  });

  @override
  State<TuileIndice> createState() => _TuileIndiceState();
}

class _TuileIndiceState extends State<TuileIndice> {
  bool _ouvert = false;

  @override
  Widget build(BuildContext context) {
    final indice = widget.indice;
    final aDetail = indice.detail.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: aDetail ? () => setState(() => _ouvert = !_ouvert) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: widget.accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    indice.libelle,
                    style: Typo.corpsFort.copyWith(fontSize: 14.5),
                  ),
                ),
                if (indice.poids > 0) ...[
                  const SizedBox(width: 10),
                  Text(
                    '+${indice.poids}',
                    style: Typo.micro.copyWith(
                      color: widget.accentTexte,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ],
                if (aDetail) ...[
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: _ouvert ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: Palette.texteFaible,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        // Le détail n'est construit que déplié : ni lu par les lecteurs
        // d'écran ni trouvable quand il est masqué.
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.topCenter,
          child: _ouvert
              ? Padding(
                  padding:
                      const EdgeInsets.only(left: 20, bottom: 14, right: 4),
                  child: Text(indice.detail, style: Typo.petit),
                )
              : const SizedBox(width: double.infinity),
        ),
        if (!widget.dernier)
          const Divider(height: 1, color: Palette.bordure),
      ],
    );
  }
}