import 'niveau_risque.dart';

class Alerte {
  final String titre;
  final String description;
  final NiveauRisque niveau;
  final DateTime date;
  final int nbSignalements;
  final String? cible;

  const Alerte({
    required this.titre,
    required this.description,
    required this.niveau,
    required this.date,
    required this.nbSignalements,
    this.cible,
  });
}
