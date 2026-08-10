import 'indice.dart';
import 'niveau_risque.dart';

/// Résultat d'une analyse de message, de conversation ou de lien.
class AnalyseResult {
  final String contenuAnalyse;
  final NiveauRisque niveau;
  final int score;
  final double confiance;
  final List<Indice> indices;
  final String explication;
  final String actionRecommandee;
  final int dureeMs;
  final List<String> categories;
  final Map<String, String?> sources;

  const AnalyseResult({
    required this.contenuAnalyse,
    required this.niveau,
    required this.score,
    required this.confiance,
    required this.indices,
    required this.explication,
    required this.actionRecommandee,
    required this.dureeMs,
    this.categories = const [],
    this.sources = const {},
  });

  factory AnalyseResult.fromJson(Map<String, dynamic> j, String contenu) {
    final score = (j['score'] ?? 0) as int;
    return AnalyseResult(
      contenuAnalyse: contenu,
      niveau: NiveauRisqueX.fromScore(score),
      score: score,
      confiance: ((j['confiance'] ?? 0) as num).toDouble(),
      indices: ((j['indices'] ?? []) as List)
          .map((e) => Indice.fromJson(e as Map<String, dynamic>))
          .toList(),
      explication: (j['explication'] ?? '') as String,
      actionRecommandee: (j['action_recommandee'] ?? '') as String,
      dureeMs: (j['duree_ms'] ?? 0) as int,
      categories: ((j['categories'] ?? []) as List).cast<String>(),
    );
  }
}
