/// Niveau de risque renvoyé par le backend (`faible` | `suspect` | `eleve`).
///
/// [inconnu] n'existe pas côté serveur : il couvre les valeurs futures que
/// cette version de l'application ne connaîtrait pas encore.
enum NiveauRisque {
  faible,
  suspect,
  eleve,
  inconnu;

  static NiveauRisque depuisApi(Object? valeur) {
    switch ('$valeur') {
      case 'faible':
        return NiveauRisque.faible;
      case 'suspect':
        return NiveauRisque.suspect;
      case 'eleve':
        return NiveauRisque.eleve;
      default:
        return NiveauRisque.inconnu;
    }
  }

  String get libelle => switch (this) {
        NiveauRisque.faible => 'RISQUE FAIBLE',
        NiveauRisque.suspect => 'SUSPECT',
        NiveauRisque.eleve => 'RISQUE ÉLEVÉ',
        NiveauRisque.inconnu => 'NON CONCLUANT',
      };

  String get libelleCourt => switch (this) {
        NiveauRisque.faible => 'Faible',
        NiveauRisque.suspect => 'Suspect',
        NiveauRisque.eleve => 'Élevé',
        NiveauRisque.inconnu => 'Inconnu',
      };
}