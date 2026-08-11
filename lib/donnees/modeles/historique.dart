import 'json.dart' as j;
import 'niveau_risque.dart';
import 'verdict.dart';

/// Une entrée de l'historique de vérifications de l'appareil.
///
/// Le verdict complet est conservé côté serveur : rouvrir une ligne réaffiche
/// le résultat détaillé sans relancer d'analyse.
class Verification {
  final int id;
  final TypeVerification type;
  final String cible;
  final String resume;
  final int score;
  final NiveauRisque niveau;
  final Map<String, dynamic> verdictBrut;
  final DateTime date;

  const Verification({
    required this.id,
    required this.type,
    required this.cible,
    required this.resume,
    required this.score,
    required this.niveau,
    required this.verdictBrut,
    required this.date,
  });

  factory Verification.depuisJson(Map<String, dynamic> json) => Verification(
        id: j.entier(json['id']),
        type: TypeVerification.depuisApi(json['type_verification']),
        cible: j.texte(json['cible']),
        resume: j.texte(json['resume']),
        score: j.entier(json['score']),
        niveau: NiveauRisque.depuisApi(json['niveau_risque']),
        verdictBrut: j.objet(json['verdict']),
        date: j.date(json['date_verification']),
      );

  /// Reconstruit le verdict détaillé pour rouvrir l'écran de résultat.
  ///
  /// Renvoie `null` pour les entrées sans verdict exploitable (sessions du
  /// Mode Vigie, dont le détail vit dans son propre écran).
  Verdict? get verdict {
    if (verdictBrut.isEmpty || verdictBrut['indices'] is! List) return null;
    return Verdict.depuisJson(verdictBrut, type: type, cible: cible);
  }
}