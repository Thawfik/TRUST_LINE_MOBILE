import 'niveau_risque.dart';

class NumeroResult {
  final String numero;
  final NiveauRisque niveau;
  final int score;
  final int nbSignalements;
  final int nbDeclarantsDistincts;
  final DateTime? dernierSignalement;
  final List<String> categories;
  final bool estOfficiel;
  final String? operateurOfficiel;
  final String message;
  final String conseil;

  const NumeroResult({
    required this.numero,
    required this.niveau,
    required this.score,
    required this.nbSignalements,
    required this.nbDeclarantsDistincts,
    required this.dernierSignalement,
    required this.categories,
    required this.estOfficiel,
    this.operateurOfficiel,
    required this.message,
    required this.conseil,
  });
}
