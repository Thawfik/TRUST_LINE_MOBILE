import 'json.dart' as j;

/// Catégories d'arnaque du référentiel backend (`CategorieCode`).
enum CategorieArnaque {
  fraudeFinanciere('fraude_financiere', 'Fraude financière'),
  phishing('phishing', 'Phishing / hameçonnage'),
  fauxConcours('faux_concours', 'Faux concours ou gain'),
  fauxRecrutement('faux_recrutement', 'Faux recrutement'),
  usurpationIdentite('usurpation_identite', 'Usurpation d\'identité'),
  fauxServiceClient('faux_service_client', 'Faux service client'),
  demandeOtpPin('demande_otp_pin', 'Demande d\'OTP / PIN'),
  autre('autre', 'Autre');

  final String code;
  final String libelle;
  const CategorieArnaque(this.code, this.libelle);

  static CategorieArnaque depuisCode(Object? code) =>
      CategorieArnaque.values.firstWhere(
        (c) => c.code == '$code',
        orElse: () => CategorieArnaque.autre,
      );
}

/// Types de cible acceptés par l'endpoint de signalement (`TypeCible`).
enum TypeCible {
  numero('numero', 'Numéro de téléphone'),
  sms('sms', 'SMS'),
  lien('lien', 'Lien'),
  site('site', 'Site Internet'),
  message('message', 'Message de messagerie');

  final String code;
  final String libelle;
  const TypeCible(this.code, this.libelle);

  static TypeCible depuisCode(Object? code) => TypeCible.values.firstWhere(
        (t) => t.code == '$code',
        orElse: () => TypeCible.message,
      );
}

/// Statut de modération d'un signalement.
enum StatutSignalement {
  enAttente('en_attente', 'En attente de modération'),
  valide('valide', 'Validé'),
  conteste('conteste', 'Contesté'),
  rejete('rejete', 'Rejeté');

  final String code;
  final String libelle;
  const StatutSignalement(this.code, this.libelle);

  static StatutSignalement depuisCode(Object? code) =>
      StatutSignalement.values.firstWhere(
        (s) => s.code == '$code',
        orElse: () => StatutSignalement.enAttente,
      );
}

/// Un signalement envoyé par cet appareil.
class Signalement {
  final int id;
  final String reference;
  final TypeCible type;
  final String cible;
  final CategorieArnaque categorie;
  final String commentaire;
  final int? montantPerdu;
  final StatutSignalement statut;
  final DateTime date;

  const Signalement({
    required this.id,
    required this.reference,
    required this.type,
    required this.cible,
    required this.categorie,
    required this.commentaire,
    required this.montantPerdu,
    required this.statut,
    required this.date,
  });

  factory Signalement.depuisJson(Map<String, dynamic> json) => Signalement(
        id: j.entier(json['id']),
        reference: j.texte(json['reference'], defaut: '—'),
        type: TypeCible.depuisCode(json['type_cible']),
        cible: j.texte(json['cible']),
        categorie: CategorieArnaque.depuisCode(json['categorie']),
        commentaire: j.texte(json['commentaire']),
        montantPerdu: j.entierOuNul(json['montant_perdu']),
        statut: StatutSignalement.depuisCode(json['statut']),
        date: j.date(json['date_creation']),
      );
}

/// Accusé de réception renvoyé juste après l'envoi d'un signalement.
class AccuseSignalement {
  final Signalement signalement;
  final String message;

  /// Réputation recalculée du numéro signalé, quand la cible en était un.
  final ReputationCible? reputation;

  const AccuseSignalement({
    required this.signalement,
    required this.message,
    required this.reputation,
  });

  factory AccuseSignalement.depuisJson(Map<String, dynamic> json) {
    final reputationBrute = j.objet(json['reputation_cible']);
    return AccuseSignalement(
      signalement: Signalement.depuisJson(json),
      message: j.texte(json['message']),
      reputation: reputationBrute.isEmpty
          ? null
          : ReputationCible.depuisJson(reputationBrute),
    );
  }
}

/// Réputation d'un numéro après prise en compte du signalement.
class ReputationCible {
  final String numeroFormate;
  final int score;
  final String niveau;
  final int nombreSignalements;

  const ReputationCible({
    required this.numeroFormate,
    required this.score,
    required this.niveau,
    required this.nombreSignalements,
  });

  factory ReputationCible.depuisJson(Map<String, dynamic> json) =>
      ReputationCible(
        numeroFormate: j.texte(
          json['numero_formate'],
          defaut: j.texte(json['numero']),
        ),
        score: j.entier(json['score_risque']),
        niveau: j.texte(json['niveau_risque']),
        nombreSignalements: j.entier(json['nombre_signalements']),
      );
}