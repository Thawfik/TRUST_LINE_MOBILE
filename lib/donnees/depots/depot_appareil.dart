import '../../core/client_api.dart';
import '../../core/config.dart';
import '../modeles/profil.dart';

/// Identité anonyme de l'appareil, profil et agrégat de l'écran d'accueil.
class DepotAppareil {
  final ClientApi _api;

  const DepotAppareil(this._api);

  /// Déclare l'installation au backend. Idempotent : appelé à chaque démarrage.
  Future<ProfilAppareil> enregistrer() async {
    final json = await _api.post(
      '/appareils/',
      corps: {
        'plateforme': Config.plateforme,
        'version_app': Config.versionApp,
        'langue': 'fr',
      },
    );
    return ProfilAppareil.depuisJson(json);
  }

  Future<ProfilAppareil> profil() async {
    final json = await _api.get('/appareils/moi/');
    return ProfilAppareil.depuisJson(json);
  }

  /// Tout l'écran d'accueil en une requête (compteurs, alertes, conseil,
  /// dernières vérifications).
  Future<DonneesAccueil> accueil() async {
    final json = await _api.get('/accueil/');
    return DonneesAccueil.depuisJson(json);
  }

  /// Vérifie que le service répond — utilisé par l'écran de démarrage.
  Future<bool> verifierService() async {
    try {
      final json = await _api.get('/health/');
      return json['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }
}