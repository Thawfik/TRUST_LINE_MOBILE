import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum NiveauRisque { faible, suspect, eleve, inconnu }

extension NiveauRisqueX on NiveauRisque {
  /// Seuils du cahier des charges (section 9) : 0-30 / 31-70 / 71-100
  static NiveauRisque fromScore(int score) {
    if (score <= 30) return NiveauRisque.faible;
    if (score <= 70) return NiveauRisque.suspect;
    return NiveauRisque.eleve;
  }

  String get libelle {
    switch (this) {
      case NiveauRisque.faible:
        return 'RISQUE FAIBLE';
      case NiveauRisque.suspect:
        return 'SUSPECT';
      case NiveauRisque.eleve:
        return 'RISQUE ÉLEVÉ';
      case NiveauRisque.inconnu:
        return 'NON RÉPERTORIÉ';
    }
  }

  String get libelleCourt {
    switch (this) {
      case NiveauRisque.faible:
        return 'Faible';
      case NiveauRisque.suspect:
        return 'Suspect';
      case NiveauRisque.eleve:
        return 'Élevé';
      case NiveauRisque.inconnu:
        return 'Inconnu';
    }
  }

  Color get couleur {
    switch (this) {
      case NiveauRisque.faible:
        return AppColors.safe;
      case NiveauRisque.suspect:
        return AppColors.suspect;
      case NiveauRisque.eleve:
        return AppColors.danger;
      case NiveauRisque.inconnu:
        return AppColors.textSecondary;
    }
  }

  Color get couleurFond {
    switch (this) {
      case NiveauRisque.faible:
        return AppColors.safeSoft;
      case NiveauRisque.suspect:
        return AppColors.suspectSoft;
      case NiveauRisque.eleve:
        return AppColors.dangerSoft;
      case NiveauRisque.inconnu:
        return const Color(0xFFEEF2F6);
    }
  }

  IconData get icone {
    switch (this) {
      case NiveauRisque.faible:
        return Icons.verified_user_rounded;
      case NiveauRisque.suspect:
        return Icons.warning_amber_rounded;
      case NiveauRisque.eleve:
        return Icons.gpp_bad_rounded;
      case NiveauRisque.inconnu:
        return Icons.help_outline_rounded;
    }
  }
}
