import 'package:flutter/material.dart';

import 'palette.dart';

/// Échelle typographique de l'application.
///
/// Volontairement contrastée : les titres portent le poids, le corps reste
/// aéré (hauteur de ligne 1.5+) pour rester lisible en plein soleil et sur les
/// petits écrans.
class Typo {
  const Typo._();

  static const TextStyle affiche = TextStyle(
    fontSize: 30,
    height: 1.15,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    color: Palette.texte,
  );

  static const TextStyle titre = TextStyle(
    fontSize: 22,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: Palette.texte,
  );

  static const TextStyle sousTitre = TextStyle(
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w700,
    color: Palette.texte,
  );

  static const TextStyle carteTitre = TextStyle(
    fontSize: 15.5,
    height: 1.35,
    fontWeight: FontWeight.w700,
    color: Palette.texte,
  );

  static const TextStyle corps = TextStyle(
    fontSize: 15,
    height: 1.55,
    color: Palette.texteDoux,
  );

  static const TextStyle corpsFort = TextStyle(
    fontSize: 15,
    height: 1.5,
    fontWeight: FontWeight.w600,
    color: Palette.texte,
  );

  static const TextStyle petit = TextStyle(
    fontSize: 13,
    height: 1.5,
    color: Palette.texteDoux,
  );

  static const TextStyle micro = TextStyle(
    fontSize: 11.5,
    height: 1.4,
    color: Palette.texteFaible,
  );

  /// Étiquette de section : petites capitales espacées.
  static const TextStyle sourcil = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.3,
    color: Palette.texteFaible,
  );

  /// Chiffres mis en avant (scores, compteurs).
  static const TextStyle chiffre = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    color: Palette.texte,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}