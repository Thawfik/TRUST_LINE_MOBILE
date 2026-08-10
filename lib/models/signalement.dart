enum CategorieArnaque {
  fraudeFinanciere('Fraude financière'),
  phishing('Phishing / hameçonnage'),
  fauxConcours('Faux concours'),
  fauxRecrutement('Faux recrutement'),
  usurpationIdentite('Usurpation d\'identité'),
  fauxServiceClient('Faux service client'),
  demandeOtpPin('Demande d\'OTP / PIN'),
  autre('Autre');

  final String libelle;
  const CategorieArnaque(this.libelle);
}

enum TypeCible { numero, sms, lien, site, message }

extension TypeCibleX on TypeCible {
  String get libelle {
    switch (this) {
      case TypeCible.numero:
        return 'Numéro de téléphone';
      case TypeCible.sms:
        return 'SMS';
      case TypeCible.lien:
        return 'Lien';
      case TypeCible.site:
        return 'Site Internet';
      case TypeCible.message:
        return 'Message de messagerie';
    }
  }
}

class Signalement {
  final int reference;
  final TypeCible type;
  final String cible;
  final CategorieArnaque categorie;
  final String? description;
  final int? montantPerdu;
  final DateTime date;
  final String statut;

  const Signalement({
    required this.reference,
    required this.type,
    required this.cible,
    required this.categorie,
    this.description,
    this.montantPerdu,
    required this.date,
    this.statut = 'enregistre',
  });
}
