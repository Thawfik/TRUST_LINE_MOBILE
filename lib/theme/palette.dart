import 'package:flutter/material.dart';

import '../donnees/modeles/niveau_risque.dart';

/// Palette « Encre & Signal », calée sur le logo TRUSTLINE.
///
/// Deux familles de couleurs, jamais mélangées :
/// * la **marque** — l'encre du logo (`#0B1F3A`) et son vert (`#20C77A`) —
///   habille la navigation, les en-têtes et les actions ;
/// * le **signal** (vert / ambre / rouge) est réservé au risque. Une couleur de
///   signal à l'écran veut toujours dire quelque chose sur le danger — jamais
///   « c'est joli ».
///
/// Chaque couleur de signal se décline en quatre tons, parce qu'une seule
/// valeur ne peut pas à la fois remplir une pastille, écrire un mot lisible et
/// teinter un fond :
///
/// | ton         | usage                                   |
/// |-------------|-----------------------------------------|
/// | `xxx`       | aplats, icônes, jauges                  |
/// | `xxxProfond`| texte sur fond clair (contraste ≥ 4.5:1)|
/// | `xxxVoile`  | fond teinté                             |
/// | `xxxLisere` | filet autour d'un fond voilé            |
class Palette {
  const Palette._();

  // -- Marque --------------------------------------------------------------
  /// L'encre du logo. Le reste de la famille en descend ou en monte.
  static const encre = Color(0xFF0B1F3A);
  static const encreProfonde = Color(0xFF071426);
  static const encreClaire = Color(0xFF14304F);
  static const encreVoilee = Color(0xFF1E4066);
  /// Filets et séparateurs posés sur l'encre.
  static const encreBrume = Color(0xFF2F5680);

  // -- Accent (le vert du logo) --------------------------------------------
  static const accent = Color(0xFF20C77A);
  static const accentVif = Color(0xFF3EE195);
  static const accentSombre = Color(0xFF0B8A57);
  static const accentProfond = Color(0xFF07603D);
  static const accentVoile = Color(0xFFE6F9F0);
  static const accentLisere = Color(0xFFBDEED9);

  // -- Fonds et matières ---------------------------------------------------
  static const fond = Color(0xFFF1F4F9);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceCreuse = Color(0xFFF3F6FB);
  static const surfaceEnfoncee = Color(0xFFE9EFF7);
  static const bordure = Color(0xFFE2E8F1);
  static const bordureForte = Color(0xFFC8D3E2);

  // -- Texte ---------------------------------------------------------------
  static const texte = Color(0xFF0B1F3A);
  static const texteDoux = Color(0xFF51637C);
  static const texteFaible = Color(0xFF8798AE);
  static const texteSurEncre = Color(0xFFEAF1FA);
  static const texteSurEncreDoux = Color(0xFF9DB2CC);
  static const texteSurEncreFaible = Color(0xFF6B85A6);

  // -- Signal (risque) -----------------------------------------------------
  static const sur = Color(0xFF12B76A);
  static const surProfond = Color(0xFF04704A);
  static const surVoile = Color(0xFFE7F8F0);
  static const surLisere = Color(0xFFA9E6C9);

  static const suspect = Color(0xFFF0A00B);
  static const suspectProfond = Color(0xFF8A5200);
  static const suspectVoile = Color(0xFFFEF5E3);
  static const suspectLisere = Color(0xFFF7D69B);

  static const danger = Color(0xFFF04438);
  static const dangerProfond = Color(0xFFB42318);
  static const dangerVoile = Color(0xFFFEECEA);
  static const dangerLisere = Color(0xFFF9C3BD);

  static const neutre = Color(0xFF64748B);
  static const neutreProfond = Color(0xFF3D4A5C);
  static const neutreVoile = Color(0xFFEEF2F7);
  static const neutreLisere = Color(0xFFD5DDE8);

  // -- Dégradés ------------------------------------------------------------
  /// Fond des en-têtes et de l'écran de démarrage. Le dégradé diagonal donne
  /// à l'encre une profondeur que l'aplat n'avait pas.
  static const degradeEncre = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF17395F), encre, encreProfonde],
    stops: [0, 0.52, 1],
  );

  /// Dégradé d'accent, pour les surfaces qui appellent à l'action.
  static const degradeAccent = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentVif, Color(0xFF10A163)],
  );

  // -- Ombres --------------------------------------------------------------
  /// Ombres teintées d'encre plutôt que de noir : posées sur un fond bleuté,
  /// une ombre grise se voit et salit.
  static const ombreCarte = [
    BoxShadow(color: Color(0x0D0B1F3A), blurRadius: 16, offset: Offset(0, 4)),
  ];
  static const ombreRelief = [
    BoxShadow(color: Color(0x140B1F3A), blurRadius: 26, offset: Offset(0, 10)),
  ];
  static const ombreEncre = [
    BoxShadow(color: Color(0x2E0B1F3A), blurRadius: 32, offset: Offset(0, 14)),
  ];
  static const ombreAccent = [
    BoxShadow(color: Color(0x4020C77A), blurRadius: 22, offset: Offset(0, 8)),
  ];
}

/// Traduction d'un niveau de risque en couleurs et en icône.
extension CouleursNiveau on NiveauRisque {
  /// Aplat : pastilles, icônes, arc de la jauge.
  Color get couleur => switch (this) {
        NiveauRisque.faible => Palette.sur,
        NiveauRisque.suspect => Palette.suspect,
        NiveauRisque.eleve => Palette.danger,
        NiveauRisque.inconnu => Palette.neutre,
      };

  /// Ton lisible : réservé au texte posé sur un fond voilé.
  Color get couleurProfonde => switch (this) {
        NiveauRisque.faible => Palette.surProfond,
        NiveauRisque.suspect => Palette.suspectProfond,
        NiveauRisque.eleve => Palette.dangerProfond,
        NiveauRisque.inconnu => Palette.neutreProfond,
      };

  Color get couleurVoilee => switch (this) {
        NiveauRisque.faible => Palette.surVoile,
        NiveauRisque.suspect => Palette.suspectVoile,
        NiveauRisque.eleve => Palette.dangerVoile,
        NiveauRisque.inconnu => Palette.neutreVoile,
      };

  Color get couleurLisere => switch (this) {
        NiveauRisque.faible => Palette.surLisere,
        NiveauRisque.suspect => Palette.suspectLisere,
        NiveauRisque.eleve => Palette.dangerLisere,
        NiveauRisque.inconnu => Palette.neutreLisere,
      };

  /// Dégradé du verdict, pour les grands aplats (bandeau de résultat).
  LinearGradient get degrade => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [couleur, Color.lerp(couleur, couleurProfonde, 0.55)!],
      );

  IconData get icone => switch (this) {
        NiveauRisque.faible => Icons.verified_user_rounded,
        NiveauRisque.suspect => Icons.warning_amber_rounded,
        NiveauRisque.eleve => Icons.gpp_bad_rounded,
        NiveauRisque.inconnu => Icons.help_outline_rounded,
      };

  /// Phrase d'accroche affichée sous le score, à la première personne.
  String get accroche => switch (this) {
        NiveauRisque.faible => 'Rien d\'alarmant détecté',
        NiveauRisque.suspect => 'Prudence, plusieurs signaux',
        NiveauRisque.eleve => 'Très probablement une arnaque',
        NiveauRisque.inconnu => 'Analyse non concluante',
      };
}