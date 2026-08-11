import 'json.dart' as j;
import 'niveau_risque.dart';

/// Un signal recherché par le Mode Vigie.
///
/// Les motifs viennent du serveur mais s'appliquent **sur le téléphone** :
/// c'est ce qui permet d'analyser un appel sans qu'aucun son ni aucun mot ne
/// quitte l'appareil.
class SignalVigie {
  final String code;
  final String libelle;
  final int poids;
  final String detail;
  final String categorie;
  final List<RegExp> motifs;

  const SignalVigie({
    required this.code,
    required this.libelle,
    required this.poids,
    required this.detail,
    required this.categorie,
    required this.motifs,
  });

  factory SignalVigie.depuisJson(Map<String, dynamic> json) => SignalVigie(
        code: j.texte(json['code']),
        libelle: j.texte(json['libelle']),
        poids: j.entier(json['poids']),
        detail: j.texte(json['detail']),
        categorie: j.texte(json['categorie']),
        motifs: _compiler(j.listeTextes(json['motifs'])),
      );

  /// Les motifs viennent de Python : une expression non supportée par Dart est
  /// ignorée plutôt que de faire échouer tout le catalogue.
  static List<RegExp> _compiler(List<String> motifs) {
    final compiles = <RegExp>[];
    for (final motif in motifs) {
      try {
        compiles.add(RegExp(motif, caseSensitive: false));
      } on FormatException {
        continue;
      }
    }
    return compiles;
  }

  bool correspond(String texte) => motifs.any((m) => m.hasMatch(texte));
}

/// Catalogue des signaux, avec son empreinte de version.
class CatalogueVigie {
  final String version;
  final List<SignalVigie> signaux;

  const CatalogueVigie({required this.version, required this.signaux});

  factory CatalogueVigie.depuisJson(Map<String, dynamic> json) => CatalogueVigie(
        version: j.texte(json['version']),
        signaux: j.listeObjets(json['signaux'], SignalVigie.depuisJson),
      );

  SignalVigie? parCode(String code) {
    for (final signal in signaux) {
      if (signal.code == code) return signal;
    }
    return null;
  }
}

/// Un élément de preuve derrière un verdict d'analyse approfondie.
///
/// Contrairement à [SignalVigie], il vient du serveur déjà évalué : le modèle
/// peut désigner des indices absents du catalogue local.
class IndiceVigie {
  final String code;
  final String libelle;
  final int poids;
  final String detail;

  const IndiceVigie({
    required this.code,
    required this.libelle,
    required this.poids,
    required this.detail,
  });

  factory IndiceVigie.depuisJson(Map<String, dynamic> json) => IndiceVigie(
        code: j.texte(json['code']),
        libelle: j.texte(json['libelle']),
        poids: j.entier(json['poids']),
        detail: j.texte(json['detail']),
      );
}

/// Verdict rendu par le modèle sur la transcription d'un appel en cours.
class AnalyseVigie {
  final int score;
  final NiveauRisque niveau;
  final List<IndiceVigie> indices;

  /// Faux quand le serveur tourne encore en mode règles seules : l'écran le
  /// signale plutôt que de laisser croire à une analyse par le modèle.
  final bool analyseMl;

  const AnalyseVigie({
    required this.score,
    required this.niveau,
    required this.indices,
    required this.analyseMl,
  });

  factory AnalyseVigie.depuisJson(Map<String, dynamic> json) => AnalyseVigie(
        score: j.entier(json['score']),
        niveau: NiveauRisque.depuisApi(json['niveau_risque']),
        indices: j.listeObjets(json['indices'], IndiceVigie.depuisJson),
        analyseMl: j.booleen(json['analyse_ml']),
      );

  static const vide = AnalyseVigie(
    score: 0,
    niveau: NiveauRisque.faible,
    indices: [],
    analyseMl: false,
  );
}

/// Résultat d'une session d'écoute, scoré par le serveur.
class SessionVigie {
  final int id;
  final int dureeSecondes;
  final List<String> signaux;
  final int score;
  final NiveauRisque niveau;
  final DateTime date;

  const SessionVigie({
    required this.id,
    required this.dureeSecondes,
    required this.signaux,
    required this.score,
    required this.niveau,
    required this.date,
  });

  factory SessionVigie.depuisJson(Map<String, dynamic> json) => SessionVigie(
        id: j.entier(json['id']),
        dureeSecondes: j.entier(json['duree_secondes']),
        signaux: j.listeTextes(json['signaux']),
        score: j.entier(json['score']),
        niveau: NiveauRisque.depuisApi(json['niveau_risque']),
        date: j.date(json['date_session']),
      );
}