import 'niveau_risque.dart';

enum TypeVerification { numero, message, lien, appel, vigie }

extension TypeVerificationX on TypeVerification {
  String get libelle {
    switch (this) {
      case TypeVerification.numero:
        return 'Numéro';
      case TypeVerification.message:
        return 'Message';
      case TypeVerification.lien:
        return 'Lien';
      case TypeVerification.appel:
        return 'Appel entrant';
      case TypeVerification.vigie:
        return 'Mode Vigie';
    }
  }
}

class HistoriqueItem {
  final TypeVerification type;
  final String cible;
  final NiveauRisque niveau;
  final int score;
  final DateTime date;

  const HistoriqueItem({
    required this.type,
    required this.cible,
    required this.niveau,
    required this.score,
    required this.date,
  });
}
