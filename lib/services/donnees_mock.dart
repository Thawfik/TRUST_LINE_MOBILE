import '../models/alerte.dart';
import '../models/conseil.dart';
import '../models/historique.dart';
import '../models/niveau_risque.dart';
import '../models/numero.dart';

/// Jeux de données factices pour la démonstration.
class DonneesMock {
  /// Numéros courts officiels — LISTE BLANCHE.
  /// ATTENTION : à remplacer par les numéros réellement publiés par les
  /// opérateurs avant la démonstration (point 13.2 du cahier des charges :
  /// aucun numéro officiel ne doit être inventé).
  static const Map<String, String> listeBlanche = {
    '1010': 'Service client opérateur (à confirmer)',
    '1234': 'Service financier mobile (à confirmer)',
  };

  static final Map<String, NumeroResult> numerosConnus = {
    '+22890112233': NumeroResult(
      numero: '+228 90 11 22 33',
      niveau: NiveauRisque.eleve,
      score: 87,
      nbSignalements: 27,
      nbDeclarantsDistincts: 21,
      dernierSignalement: DateTime.now().subtract(const Duration(hours: 6)),
      categories: ['Faux agent', 'Fraude financière', 'Demande de code'],
      estOfficiel: false,
      message: 'Ce numéro a été signalé par 21 personnes distinctes ce mois-ci.',
      conseil: 'Ne rappelez pas. Ne communiquez aucun code. Bloquez le numéro.',
    ),
    '+22870445566': NumeroResult(
      numero: '+228 70 44 55 66',
      niveau: NiveauRisque.suspect,
      score: 54,
      nbSignalements: 6,
      nbDeclarantsDistincts: 4,
      dernierSignalement: DateTime.now().subtract(const Duration(days: 3)),
      categories: ['Faux concours'],
      estOfficiel: false,
      message: 'Quelques signalements récents, sans validation par la modération.',
      conseil: 'Prudence. Ne transmettez aucune information personnelle.',
    ),
    '+22891778899': NumeroResult(
      numero: '+228 91 77 88 99',
      niveau: NiveauRisque.faible,
      score: 8,
      nbSignalements: 0,
      nbDeclarantsDistincts: 0,
      dernierSignalement: null,
      categories: [],
      estOfficiel: false,
      message: 'Aucun signalement enregistré pour ce numéro.',
      conseil: 'Aucun signal négatif. Restez néanmoins vigilant.',
    ),
  };

  /// Recherche un numéro dans la base simulée.
  static Future<NumeroResult> chercherNumero(String saisie) async {
    await Future.delayed(const Duration(milliseconds: 420));
    final normalise = normaliser(saisie);

    if (listeBlanche.containsKey(saisie.trim())) {
      return NumeroResult(
        numero: saisie.trim(),
        niveau: NiveauRisque.faible,
        score: 0,
        nbSignalements: 0,
        nbDeclarantsDistincts: 0,
        dernierSignalement: null,
        categories: const [],
        estOfficiel: true,
        operateurOfficiel: listeBlanche[saisie.trim()],
        message: 'Numéro court figurant dans la liste blanche officielle.',
        conseil: 'Ce numéro est légitime. Il ne vous demandera jamais votre code PIN.',
      );
    }

    if (numerosConnus.containsKey(normalise)) {
      return numerosConnus[normalise]!;
    }

    return NumeroResult(
      numero: formater(normalise),
      niveau: NiveauRisque.inconnu,
      score: 12,
      nbSignalements: 0,
      nbDeclarantsDistincts: 0,
      dernierSignalement: null,
      categories: const [],
      estOfficiel: false,
      message: 'Ce numéro n\'est pas répertorié dans notre base de signalements.',
      conseil:
          'Absence de signalement ne signifie pas absence de risque. Ne communiquez jamais un code reçu par SMS.',
    );
  }

  static String normaliser(String saisie) {
    var n = saisie.replaceAll(RegExp(r'[\s\-\.\(\)]'), '');
    if (n.startsWith('00228')) n = '+${n.substring(2)}';
    if (!n.startsWith('+') && n.length == 8) n = '+228$n';
    if (!n.startsWith('+') && n.startsWith('228')) n = '+$n';
    return n;
  }

  static String formater(String e164) {
    if (e164.startsWith('+228') && e164.length == 12) {
      final d = e164.substring(4);
      return '+228 ${d.substring(0, 2)} ${d.substring(2, 4)} ${d.substring(4, 6)} ${d.substring(6, 8)}';
    }
    return e164;
  }

  static final List<Alerte> alertes = [
    Alerte(
      titre: 'Campagne « faux dépôt Mobile Money »',
      description:
          'Vague de SMS annonçant un dépôt reçu par erreur, suivie d\'un appel demandant de renvoyer la somme. 340 signalements en 72 heures.',
      niveau: NiveauRisque.eleve,
      date: DateTime.now().subtract(const Duration(hours: 4)),
      nbSignalements: 340,
      cible: 'SMS + appel',
    ),
    Alerte(
      titre: 'Faux site de vérification de compte',
      description:
          'Un domaine imitant un service financier local collecte identifiants et codes PIN. Diffusé par lien WhatsApp.',
      niveau: NiveauRisque.eleve,
      date: DateTime.now().subtract(const Duration(days: 1)),
      nbSignalements: 118,
      cible: 'Lien / site',
    ),
    Alerte(
      titre: 'Fausses offres de recrutement',
      description:
          'Messages proposant un emploi avec « frais de dossier » à verser avant l\'entretien. En hausse sur les réseaux sociaux.',
      niveau: NiveauRisque.suspect,
      date: DateTime.now().subtract(const Duration(days: 2)),
      nbSignalements: 62,
      cible: 'Messagerie',
    ),
    Alerte(
      titre: 'Faux gains de tombola',
      description:
          'SMS annonçant un gain de 500 000 FCFA avec un lien de « récupération ». Campagne récurrente.',
      niveau: NiveauRisque.suspect,
      date: DateTime.now().subtract(const Duration(days: 4)),
      nbSignalements: 45,
      cible: 'SMS',
    ),
  ];

  static final List<HistoriqueItem> historique = [
    HistoriqueItem(
      type: TypeVerification.message,
      cible: 'Felicitations ! Vous avez gagne 500 000 FCFA...',
      niveau: NiveauRisque.eleve,
      score: 88,
      date: DateTime.now().subtract(const Duration(minutes: 25)),
    ),
    HistoriqueItem(
      type: TypeVerification.numero,
      cible: '+228 90 11 22 33',
      niveau: NiveauRisque.eleve,
      score: 87,
      date: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    HistoriqueItem(
      type: TypeVerification.lien,
      cible: 'tmoney-verification-tg.xyz/login',
      niveau: NiveauRisque.eleve,
      score: 95,
      date: DateTime.now().subtract(const Duration(hours: 5)),
    ),
    HistoriqueItem(
      type: TypeVerification.numero,
      cible: '+228 70 44 55 66',
      niveau: NiveauRisque.suspect,
      score: 54,
      date: DateTime.now().subtract(const Duration(days: 1)),
    ),
    HistoriqueItem(
      type: TypeVerification.message,
      cible: 'Votre colis est en attente de livraison...',
      niveau: NiveauRisque.faible,
      score: 18,
      date: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];

  static const List<Conseil> conseils = [
    Conseil(
      titre: 'Ne partagez jamais un code reçu par SMS',
      resume:
          'Aucun agent, aucune banque, aucun opérateur ne vous demandera votre code OTP ou votre PIN.',
      points: [
        'Un code reçu par SMS sert à valider VOTRE opération, pas celle d\'un tiers.',
        'Si quelqu\'un vous le demande au téléphone, c\'est une arnaque, sans exception.',
        'Raccrochez et rappelez le service par un numéro que vous avez cherché vous-même.',
      ],
    ),
    Conseil(
      titre: 'Le faux dépôt par erreur',
      resume:
          'Vous recevez un SMS annonçant un dépôt, puis un appel vous demandant de le renvoyer.',
      points: [
        'Vérifiez toujours votre solde réel via le menu officiel de votre opérateur.',
        'Un SMS peut être falsifié : l\'expéditeur affiché n\'est pas une preuve.',
        'Si le dépôt n\'existe pas, vous enverriez votre propre argent.',
      ],
    ),
    Conseil(
      titre: 'Les promesses de gain',
      resume:
          'Vous ne pouvez pas gagner à une loterie à laquelle vous n\'avez jamais joué.',
      points: [
        'Aucun gain légitime n\'exige un paiement préalable pour être débloqué.',
        'Les liens de « récupération » mènent à des pages de collecte de données.',
        'Signalez ces messages pour protéger les autres utilisateurs.',
      ],
    ),
    Conseil(
      titre: 'Reconnaître un faux site',
      resume:
          'Les faux sites imitent l\'apparence des services légitimes à l\'identique.',
      points: [
        'Lisez l\'adresse complète dans la barre du navigateur, caractère par caractère.',
        'Méfiez-vous des extensions inhabituelles et des liens raccourcis.',
        'Ne saisissez jamais vos identifiants depuis un lien reçu par message.',
      ],
    ),
    Conseil(
      titre: 'Les faux recrutements',
      resume:
          'Une offre d\'emploi qui demande de l\'argent n\'est pas une offre d\'emploi.',
      points: [
        'Aucun employeur sérieux ne facture des « frais de dossier » à un candidat.',
        'Vérifiez l\'existence de l\'entreprise et son adresse physique.',
        'Méfiez-vous des offres reçues sans avoir postulé.',
      ],
    ),
  ];

  /// Signaux détectés par le Mode Vigie pendant la démonstration.
  static const List<String> signauxVigie = [
    'Demande de code PIN',
    'Urgence artificielle',
    'Identité prétendue : « agent du service »',
    'Demande de transfert',
    'Menace de suspension de compte',
  ];

  /// Message de démonstration à coller pendant le pitch.
  static const String messageDemo =
      'Felicitations ! Vous avez gagne 500 000 FCFA a la tombola annuelle. '
      'Pour recuperer votre recompense, composez *145*7# et confirmez avec votre code PIN. '
      'Offre valable 24h seulement. Cliquez ici : http://tombola-gain-tg.xyz/claim';
}
