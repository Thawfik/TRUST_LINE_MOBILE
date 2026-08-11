/// Les façons d'afficher la marque TRUSTLINE.
///
/// Les images viennent de `assets/marque/`, régénérées depuis le logo d'origine
/// par `tool/marque/generer.py`. Chaque visuel existe en deux encres : la
/// version d'origine pour les fonds clairs, la version claire pour les fonds
/// d'encre.
library;

import 'package:flutter/material.dart';

import '../../theme/palette.dart';

/// Largeur du verrou complet sur les écrans de lancement, en pixels logiques.
///
/// La même valeur est utilisée par les écrans de lancement natifs (Android et
/// iOS) : le passage du splash système à l'écran Flutter se fait alors sans
/// que le logo bouge.
const double largeurVerrouLancement = 220;

/// L'écusson seul : le « TL » dans son bouclier.
class Ecusson extends StatelessWidget {
  /// Hauteur de l'écusson. Sa largeur suit (il est plus haut que large).
  final double taille;

  /// Vrai sur un fond d'encre : le bouclier et le « T » passent en blanc.
  final bool clair;

  const Ecusson({super.key, required this.taille, this.clair = false});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      clair ? 'assets/marque/ecusson_clair.png' : 'assets/marque/ecusson.png',
      height: taille,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}

/// Le verrou complet : écusson + TRUSTLINE + signature.
class VerrouMarque extends StatelessWidget {
  final double largeur;
  final bool clair;

  const VerrouMarque({super.key, required this.largeur, this.clair = false});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'TRUSTLINE — connecter, protéger, assurer',
      image: true,
      child: Image.asset(
        clair ? 'assets/marque/logo_clair.png' : 'assets/marque/logo.png',
        width: largeur,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    );
  }
}

/// Le mot « TRUSTLINE » composé en texte, dans les deux couleurs du logo.
///
/// Préféré à l'image dès que le mot est petit : la typographie reste nette à
/// toutes les tailles, là où une image de 20 pixels de haut baverait.
class MotMarque extends StatelessWidget {
  final double taille;
  final bool clair;

  const MotMarque({super.key, this.taille = 16, this.clair = true});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: taille,
      fontWeight: FontWeight.w800,
      letterSpacing: taille * 0.11,
      height: 1,
      color: clair ? Colors.white : Palette.encre,
    );

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: 'TRUST', style: style),
          TextSpan(
            text: 'LINE',
            style: style.copyWith(
              color: clair ? Palette.accent : Palette.accentSombre,
            ),
          ),
        ],
      ),
      semanticsLabel: 'TRUSTLINE',
    );
  }
}

/// Halo diffus posé derrière l'écusson sur les fonds d'encre.
///
/// C'est ce qui distingue un logo « collé sur du bleu » d'un logo éclairé : la
/// lueur verte donne au bouclier une source de lumière.
class HaloMarque extends StatelessWidget {
  final double taille;
  final Widget enfant;
  final double intensite;

  const HaloMarque({
    super.key,
    required this.taille,
    required this.enfant,
    this.intensite = 0.30,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: taille,
      height: taille,
      child: Stack(
        alignment: Alignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Palette.accent.withValues(alpha: intensite),
                  Palette.accent.withValues(alpha: 0),
                ],
                stops: const [0.15, 1],
              ),
            ),
            child: SizedBox(width: taille, height: taille),
          ),
          enfant,
        ],
      ),
    );
  }
}