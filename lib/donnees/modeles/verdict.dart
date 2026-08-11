import 'json.dart' as j;
import 'niveau_risque.dart';

/// Ce que l'utilisateur a fait vérifier.
enum TypeVerification {
  numero,
  message,
  lien,
  appel,
  vigie;

  static TypeVerification depuisApi(Object? valeur) => switch ('$valeur') {
        'numero' => TypeVerification.numero,
        'message' => TypeVerification.message,
        'lien' => TypeVerification.lien,
        'appel' => TypeVerification.appel,
        'vigie' => TypeVerification.vigie,
        _ => TypeVerification.message,
      };

  String get libelle => switch (this) {
        TypeVerification.numero => 'Numéro',
        TypeVerification.message => 'Message',
        TypeVerification.lien => 'Lien',
        TypeVerification.appel => 'Appel entrant',
        TypeVerification.vigie => 'Mode Vigie',
      };
}

/// Un signal détecté, avec le poids qu'il a pesé dans le score.
///
/// C'est la brique qui rend le verdict explicable : aucun score n'est affiché
/// sans la liste des indices qui l'ont produit.
class Indice {
  final String code;
  final String libelle;
  final int poids;
  final String detail;
  final String categorie;

  const Indice({
    required this.code,
    required this.libelle,
    required this.poids,
    required this.detail,
    required this.categorie,
  });

  factory Indice.depuisJson(Map<String, dynamic> json) => Indice(
        code: j.texte(json['code']),
        libelle: j.texte(json['libelle']),
        poids: j.entier(json['poids']),
        detail: j.texte(json['detail']),
        categorie: j.texte(json['categorie']),
      );
}

/// Verdict normalisé, quelle que soit la cible analysée.
///
/// Les endpoints numéro / message / lien partagent le même socle (score,
/// niveau, indices, explication, action) ; les champs spécifiques à un type
/// restent nuls pour les autres.
class Verdict {
  final TypeVerification type;

  /// Ce qui a été soumis, tel qu'on le réaffiche à l'écran.
  final String cible;

  final int score;
  final NiveauRisque niveau;
  final List<Indice> indices;
  final String recommandation;
  final String explication;
  final String actionRecommandee;
  final List<String> categories;
  final double confiance;
  final int dureeMs;

  // --- Spécifique numéro ---
  final String? numero;
  final String? numeroFormate;
  final bool estListeBlanche;
  final String? organisation;
  final int nombreSignalements;
  final int nombreDeclarants;
  final DateTime? dernierSignalement;

  // --- Spécifique lien ---
  final String? domaine;

  // --- Spécifique message ---
  final List<String> liensExtraits;
  final List<String> numerosExtraits;

  const Verdict({
    required this.type,
    required this.cible,
    required this.score,
    required this.niveau,
    required this.indices,
    required this.recommandation,
    required this.explication,
    required this.actionRecommandee,
    required this.categories,
    required this.confiance,
    required this.dureeMs,
    this.numero,
    this.numeroFormate,
    this.estListeBlanche = false,
    this.organisation,
    this.nombreSignalements = 0,
    this.nombreDeclarants = 0,
    this.dernierSignalement,
    this.domaine,
    this.liensExtraits = const [],
    this.numerosExtraits = const [],
  });

  /// Libellé principal affiché en tête du résultat.
  String get titreCible => numeroFormate ?? cible;

  bool get aDesIndices => indices.isNotEmpty;

  factory Verdict.depuisJson(
    Map<String, dynamic> json, {
    required TypeVerification type,
    required String cible,
  }) {
    return Verdict(
      type: type,
      cible: cible,
      score: j.entier(json['score']),
      niveau: NiveauRisque.depuisApi(json['niveau_risque']),
      indices: j.listeObjets(json['indices'], Indice.depuisJson),
      recommandation: j.texte(json['recommandation']),
      explication: j.texte(json['explication']),
      actionRecommandee: j.texte(json['action_recommandee']),
      categories: j.listeTextes(json['categories']),
      confiance: j.reel(json['confiance']),
      dureeMs: j.entier(json['duree_ms']),
      numero: j.texteOuNul(json['numero']),
      numeroFormate: j.texteOuNul(json['numero_formate']),
      estListeBlanche: j.booleen(json['est_liste_blanche']),
      organisation: j.texteOuNul(json['organisation']),
      nombreSignalements: j.entier(json['nombre_signalements']),
      nombreDeclarants: j.entier(json['nombre_declarants']),
      dernierSignalement: j.dateOuNul(json['date_dernier_signalement']),
      domaine: j.texteOuNul(json['domaine']),
      liensExtraits: j.listeTextes(json['liens_extraits']),
      numerosExtraits: j.listeTextes(json['numeros_extraits']),
    );
  }
}