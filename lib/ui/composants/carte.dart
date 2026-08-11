import 'package:flutter/material.dart';

import '../../theme/palette.dart';
import '../../theme/theme.dart';
import '../../theme/typographie.dart';

/// Carte de base : fond blanc, filet fin, coins arrondis, ombre discrète.
///
/// L'ombre est teintée d'encre et non de noir : posée sur le fond bleuté de
/// l'application, une ombre grise se voit et salit.
///
/// [rail] ajoute une barre de couleur à gauche — c'est le seul endroit où une
/// carte prend une couleur de signal, pour marquer le niveau de risque.
class Carte extends StatelessWidget {
  /// Épaisseur de la barre de couleur affichée à gauche quand [rail] est fourni.
  static const double _largeurRail = 4;

  final Widget enfant;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry marge;
  final EdgeInsetsGeometry rembourrage;
  final Color fond;
  final Color? couleurBordure;
  final Color? rail;

  /// Dégradé de fond. Il remplace [fond] quand il est fourni — réservé aux
  /// cartes qui portent la marque (le conseil du jour, par exemple).
  final Gradient? degrade;

  /// Ombre portée. `const []` pour une carte posée à plat, [Palette.ombreRelief]
  /// pour celles qui doivent flotter au-dessus du reste.
  final List<BoxShadow> ombres;

  const Carte({
    super.key,
    required this.enfant,
    this.onTap,
    this.marge = EdgeInsets.zero,
    this.rembourrage = const EdgeInsets.all(18),
    this.fond = Palette.surface,
    this.couleurBordure,
    this.rail,
    this.degrade,
    this.ombres = Palette.ombreCarte,
  });

  @override
  Widget build(BuildContext context) {
    final rayon = BorderRadius.circular(ThemeTrust.rayon);

    Widget contenu = Padding(padding: rembourrage, child: enfant);
    if (rail != null) {
      // Le rail est empilé, pas mis en ligne : un Row en
      // CrossAxisAlignment.stretch imposerait une hauteur infinie à ses enfants
      // dès que la carte est dans une liste (hauteur non bornée). Ici le Stack
      // se dimensionne sur le contenu, et le rail s'étire ensuite sur cette
      // hauteur.
      contenu = Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(left: _largeurRail),
            child: contenu,
          ),
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: _largeurRail,
            child: ColoredBox(color: rail!),
          ),
        ],
      );
    }

    return Container(
      margin: marge,
      decoration: BoxDecoration(
        color: degrade == null ? fond : null,
        gradient: degrade,
        borderRadius: rayon,
        border: Border.all(color: couleurBordure ?? Palette.bordure),
        boxShadow: ombres,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: rayon,
          child: contenu,
        ),
      ),
    );
  }
}

/// Titre de section : sourcil en capitales + intitulé, avec action optionnelle.
class TitreSection extends StatelessWidget {
  final String sourcil;
  final String titre;
  final String? actionTexte;
  final VoidCallback? onAction;

  const TitreSection({
    super.key,
    required this.sourcil,
    required this.titre,
    this.actionTexte,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(sourcil.toUpperCase(), style: Typo.sourcil),
              const SizedBox(height: 5),
              Text(titre, style: Typo.sousTitre),
            ],
          ),
        ),
        if (actionTexte != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(actionTexte!),
          ),
      ],
    );
  }
}