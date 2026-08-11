import 'historique.dart';
import 'json.dart' as j;
import 'veille.dart';

/// Compteurs propres à cet appareil.
class StatistiquesAppareil {
  final int verifications;
  final int menacesDetectees;
  final int signalements;
  final int signalementsValides;
  final int sessionsVigie;

  const StatistiquesAppareil({
    required this.verifications,
    required this.menacesDetectees,
    required this.signalements,
    required this.signalementsValides,
    required this.sessionsVigie,
  });

  static const vide = StatistiquesAppareil(
    verifications: 0,
    menacesDetectees: 0,
    signalements: 0,
    signalementsValides: 0,
    sessionsVigie: 0,
  );

  factory StatistiquesAppareil.depuisJson(Map<String, dynamic> json) =>
      StatistiquesAppareil(
        verifications: j.entier(json['verifications']),
        menacesDetectees: j.entier(json['menaces_detectees']),
        signalements: j.entier(json['signalements']),
        signalementsValides: j.entier(json['signalements_valides']),
        sessionsVigie: j.entier(json['sessions_vigie']),
      );
}

/// Compteurs de toute la communauté Trustline.
class StatistiquesCommunaute {
  final int signalements;
  final int numerosSuivis;
  final int analyses;
  final int numerosRisqueEleve;

  const StatistiquesCommunaute({
    required this.signalements,
    required this.numerosSuivis,
    required this.analyses,
    required this.numerosRisqueEleve,
  });

  static const vide = StatistiquesCommunaute(
    signalements: 0,
    numerosSuivis: 0,
    analyses: 0,
    numerosRisqueEleve: 0,
  );

  factory StatistiquesCommunaute.depuisJson(Map<String, dynamic> json) =>
      StatistiquesCommunaute(
        signalements: j.entier(json['signalements']),
        numerosSuivis: j.entier(json['numeros_suivis']),
        analyses: j.entier(json['analyses']),
        numerosRisqueEleve: j.entier(json['numeros_risque_eleve']),
      );
}

/// Profil anonyme de l'appareil (écran Profil).
class ProfilAppareil {
  final String deviceId;
  final String plateforme;
  final String versionApp;
  final DateTime membreDepuis;
  final StatistiquesAppareil statistiques;
  final StatistiquesCommunaute communaute;

  const ProfilAppareil({
    required this.deviceId,
    required this.plateforme,
    required this.versionApp,
    required this.membreDepuis,
    required this.statistiques,
    required this.communaute,
  });

  factory ProfilAppareil.depuisJson(Map<String, dynamic> json) => ProfilAppareil(
        deviceId: j.texte(json['device_id']),
        plateforme: j.texte(json['plateforme']),
        versionApp: j.texte(json['version_app']),
        membreDepuis: j.date(json['membre_depuis']),
        statistiques:
            StatistiquesAppareil.depuisJson(j.objet(json['statistiques'])),
        communaute:
            StatistiquesCommunaute.depuisJson(j.objet(json['communaute'])),
      );
}

/// Tout ce que l'écran d'accueil affiche, en une seule requête.
class DonneesAccueil {
  final StatistiquesAppareil statistiques;
  final StatistiquesCommunaute communaute;
  final List<Alerte> alertes;
  final Conseil? conseilDuJour;
  final List<Verification> verificationsRecentes;

  const DonneesAccueil({
    required this.statistiques,
    required this.communaute,
    required this.alertes,
    required this.conseilDuJour,
    required this.verificationsRecentes,
  });

  factory DonneesAccueil.depuisJson(Map<String, dynamic> json) {
    final conseil = j.objet(json['conseil_du_jour']);
    return DonneesAccueil(
      statistiques:
          StatistiquesAppareil.depuisJson(j.objet(json['statistiques'])),
      communaute:
          StatistiquesCommunaute.depuisJson(j.objet(json['communaute'])),
      alertes: j.listeObjets(json['alertes'], Alerte.depuisJson),
      conseilDuJour: conseil.isEmpty ? null : Conseil.depuisJson(conseil),
      verificationsRecentes: j.listeObjets(
        json['verifications_recentes'],
        Verification.depuisJson,
      ),
    );
  }
}