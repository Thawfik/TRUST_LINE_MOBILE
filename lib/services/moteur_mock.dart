import '../models/analyse.dart';
import '../models/indice.dart';
import '../models/niveau_risque.dart';

/// Moteur de détection SIMULÉ.
///
/// Il reproduit fidèlement le niveau 1 du moteur réel (moteur de règles,
/// section 8.2 du cahier des charges) afin que la démonstration reste
/// crédible : le jury peut saisir n'importe quel texte et obtenir un verdict
/// cohérent et explicable.
///
/// Il sera remplacé par l'appel HTTP à /v1/analyser sans changer les écrans.
class MoteurMock {
  static final List<_Regle> _regles = [
    _Regle(
      code: 'demande_otp_pin',
      libelle: 'Demande de code OTP ou PIN',
      poids: 35,
      motif: r'\b(otp|pin|code secret|code de v[ée]rification|code re[çc]u|mot de passe)\b',
      detail: 'Aucun service légitime ne demande jamais votre code de validation.',
      categorie: 'demande_de_code',
    ),
    _Regle(
      code: 'scenario_depot_erreur',
      libelle: 'Scénario de dépôt par erreur',
      poids: 40,
      motif: r'(d[ée]p[ôo]t|vous avez re[çc]u|transfert re[çc]u|par erreur|renvoy?er? l.argent)',
      detail: 'Motif de dépôt non sollicité — arnaque mobile money la plus répandue.',
      categorie: 'fraude_financiere',
    ),
    _Regle(
      code: 'promesse_gain',
      libelle: 'Promesse de gain',
      poids: 30,
      motif: r'(f[ée]licitation|vous avez gagn[ée]|gagnant|tombola|r[ée]compense|prix de|loterie|cadeau)',
      detail: 'Promesse de gain non sollicitée, motif classique de faux concours.',
      categorie: 'faux_concours',
    ),
    _Regle(
      code: 'urgence_artificielle',
      libelle: 'Urgence artificielle',
      poids: 18,
      motif: r'(urgent|imm[ée]diat|tout de suite|avant \d+ ?h|expire|derni[èe]re chance|d[ée]lai)',
      detail: 'La pression temporelle empêche la victime de réfléchir ou de vérifier.',
      categorie: 'manipulation',
    ),
    _Regle(
      code: 'lien_suspect',
      libelle: 'Lien suspect détecté',
      poids: 22,
      motif: r'(https?://|www\.|bit\.ly|tinyurl|cutt\.ly|cliquez (sur|ici))',
      detail: 'Le message contient un lien menant hors des canaux officiels.',
      categorie: 'phishing',
    ),
    _Regle(
      code: 'fausse_identite',
      libelle: 'Identité prétendue non vérifiable',
      poids: 15,
      motif: r'(agent (de|du)|service client|op[ée]rateur|votre banque|support technique|administration)',
      detail: 'Le message se réclame d\'une institution sans preuve d\'identité.',
      categorie: 'usurpation_identite',
    ),
    _Regle(
      code: 'code_ussd_non_officiel',
      libelle: 'Code USSD non officiel',
      poids: 28,
      motif: r'\*\d{3,4}(\*\d+)*#',
      detail: 'Ce code ne figure pas dans la liste blanche des codes publiés.',
      categorie: 'fraude_financiere',
    ),
    _Regle(
      code: 'demande_transfert',
      libelle: 'Demande de transfert d\'argent',
      poids: 25,
      motif: r'(envoy(ez|er)|transf[ée]r|payer|versez|d[ée]posez).{0,25}(\d{3,}|fcfa|f cfa)',
      detail: 'Sollicitation directe d\'un mouvement d\'argent.',
      categorie: 'fraude_financiere',
    ),
    _Regle(
      code: 'faux_recrutement',
      libelle: 'Offre d\'emploi ou de bourse non sollicitée',
      poids: 20,
      motif: r'(recrutement|offre d.emploi|bourse d.[ée]tude|visa|embauche imm)',
      detail: 'Les offres non sollicitées avec frais de dossier sont frauduleuses.',
      categorie: 'faux_recrutement',
    ),
  ];

  /// Analyse un message ou une conversation.
  static Future<AnalyseResult> analyserMessage(String contenu) async {
    final debut = DateTime.now();
    await Future.delayed(const Duration(milliseconds: 900));

    final texte = contenu.toLowerCase();
    final indices = <Indice>[];
    final categories = <String>{};
    var score = 0;

    for (final regle in _regles) {
      if (RegExp(regle.motif, caseSensitive: false).hasMatch(texte)) {
        indices.add(Indice(
          regle: regle.code,
          libelle: regle.libelle,
          poids: regle.poids,
          detail: regle.detail,
        ));
        categories.add(regle.categorie);
        score += regle.poids;
      }
    }

    if (score > 100) score = 100;

    // Le classifieur ML apporte un appoint (niveau 2 du moteur réel).
    if (indices.length >= 2) {
      final proba = (0.72 + indices.length * 0.05).clamp(0.0, 0.98);
      indices.add(Indice(
        regle: 'ml_classifieur',
        libelle: 'Classifieur TF-IDF',
        poids: 0,
        detail:
            'Probabilité d\'arnaque estimée : ${proba.toStringAsFixed(2)}',
      ));
    }

    final niveau = NiveauRisqueX.fromScore(score);
    final duree = DateTime.now().difference(debut).inMilliseconds;

    return AnalyseResult(
      contenuAnalyse: contenu,
      niveau: niveau,
      score: score,
      confiance: indices.isEmpty ? 0.64 : (0.70 + indices.length * 0.04).clamp(0.0, 0.95),
      indices: indices,
      explication: _explication(niveau, indices),
      actionRecommandee: _action(niveau),
      dureeMs: duree,
      categories: categories.toList(),
    );
  }

  /// Analyse d'un lien / d'une URL.
  static Future<AnalyseResult> analyserLien(String url) async {
    final debut = DateTime.now();
    await Future.delayed(const Duration(milliseconds: 800));

    final u = url.toLowerCase().trim();
    final indices = <Indice>[];
    var score = 0;

    const marques = ['tmoney', 't-money', 'flooz', 'moov', 'togocom', 'yas', 'mixx'];
    final imiteMarque = marques.any((m) => u.contains(m)) && !u.endsWith('.tg');
    if (imiteMarque) {
      score += 45;
      indices.add(const Indice(
        regle: 'typosquatting_marque',
        libelle: 'Imitation d\'une marque locale',
        poids: 45,
        detail: 'Le domaine reprend le nom d\'un service financier sans en être le domaine officiel.',
      ));
    }

    if (RegExp(r'(verif|secure|login|confirm|update|account|compte)').hasMatch(u)) {
      score += 20;
      indices.add(const Indice(
        regle: 'mot_cle_phishing',
        libelle: 'Vocabulaire typique du phishing',
        poids: 20,
        detail: 'Le chemin de l\'URL contient un terme de mise en confiance.',
      ));
    }

    if (u.startsWith('http://')) {
      score += 15;
      indices.add(const Indice(
        regle: 'absence_https',
        libelle: 'Connexion non chiffrée',
        poids: 15,
        detail: 'Le site n\'utilise pas HTTPS : les données saisies circulent en clair.',
      ));
    }

    if (RegExp(r'(bit\.ly|tinyurl|cutt\.ly|is\.gd|t\.co)').hasMatch(u)) {
      score += 20;
      indices.add(const Indice(
        regle: 'url_raccourcie',
        libelle: 'URL raccourcie',
        poids: 20,
        detail: 'La destination réelle du lien est masquée.',
      ));
    }

    if (RegExp(r'\.(xyz|top|tk|ml|ga|cf|club|online)(/|$)').hasMatch(u)) {
      score += 18;
      indices.add(const Indice(
        regle: 'tld_suspect',
        libelle: 'Extension de domaine à risque',
        poids: 18,
        detail: 'Cette extension est massivement utilisée pour des campagnes de phishing.',
      ));
    }

    if (score > 100) score = 100;
    final niveau = NiveauRisqueX.fromScore(score);
    final duree = DateTime.now().difference(debut).inMilliseconds;

    return AnalyseResult(
      contenuAnalyse: url,
      niveau: niveau,
      score: score,
      confiance: 0.86,
      indices: indices,
      dureeMs: duree,
      explication: niveau == NiveauRisque.faible
          ? 'Aucun signal de phishing connu n\'a été détecté sur cette adresse. Restez néanmoins attentif si le site vous demande vos identifiants.'
          : 'Cette adresse présente plusieurs caractéristiques associées aux pages de collecte d\'identifiants. Elle imite l\'apparence d\'un service légitime pour vous faire saisir vos données.',
      actionRecommandee: niveau == NiveauRisque.faible
          ? 'Vérifiez tout de même l\'adresse dans la barre du navigateur avant toute saisie.'
          : 'N\'entrez aucun identifiant, aucun code, aucune donnée bancaire sur ce site. Fermez la page.',
      sources: {
        'google_safe_browsing': niveau == NiveauRisque.eleve ? 'SOCIAL_ENGINEERING' : null,
        'phishtank': niveau == NiveauRisque.eleve ? 'verified_phish' : null,
        'urlhaus': null,
        'urlscan': niveau == NiveauRisque.faible ? 'clean' : 'suspicious',
      },
    );
  }

  static String _explication(NiveauRisque niveau, List<Indice> indices) {
    if (indices.isEmpty) {
      return 'Aucun motif d\'arnaque connu n\'a été identifié dans ce contenu. '
          'Cela ne garantit pas son authenticité : restez prudent si on vous demande un code ou de l\'argent.';
    }
    if (niveau == NiveauRisque.eleve) {
      return 'Ce contenu combine plusieurs techniques de manipulation utilisées dans les campagnes '
          'frauduleuses observées au Togo. Le mécanisme consiste à créer un sentiment d\'urgence '
          'ou d\'aubaine pour vous pousser à agir avant d\'avoir vérifié.';
    }
    if (niveau == NiveauRisque.suspect) {
      return 'Ce contenu présente des signaux partiellement associés à des arnaques connues. '
          'Il peut être légitime, mais il mérite une vérification auprès du service concerné '
          'par un canal officiel que vous choisissez vous-même.';
    }
    return 'Peu de signaux d\'alerte détectés sur ce contenu.';
  }

  static String _action(NiveauRisque niveau) {
    switch (niveau) {
      case NiveauRisque.eleve:
        return 'Ne répondez pas, ne composez aucun code, ne cliquez sur aucun lien. Supprimez le message et signalez-le.';
      case NiveauRisque.suspect:
        return 'Ne transmettez aucun code. Contactez le service concerné via un numéro officiel que vous avez vous-même trouvé.';
      case NiveauRisque.faible:
        return 'Aucune action particulière. Restez vigilant si on vous demande un code ou un paiement.';
      case NiveauRisque.inconnu:
        return 'Contenu non concluant. Redoublez de prudence.';
    }
  }
}

class _Regle {
  final String code;
  final String libelle;
  final int poids;
  final String motif;
  final String detail;
  final String categorie;

  const _Regle({
    required this.code,
    required this.libelle,
    required this.poids,
    required this.motif,
    required this.detail,
    required this.categorie,
  });
}
