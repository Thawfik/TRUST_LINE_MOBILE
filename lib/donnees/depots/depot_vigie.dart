import '../../core/client_api.dart';
import '../modeles/vigie.dart';

/// Mode Vigie : catalogue de signaux + envoi du résumé d'une session.
class DepotVigie {
  final ClientApi _api;

  const DepotVigie(this._api);

  /// Télécharge les signaux à appliquer localement pendant l'écoute.
  Future<CatalogueVigie> catalogue() async {
    final json = await _api.get('/vigie/signaux/');
    return CatalogueVigie.depuisJson(json);
  }

  /// Soumet la transcription accumulée au modèle entraîné.
  ///
  /// À n'appeler qu'après consentement explicite : c'est le seul appel du Mode
  /// Vigie qui transmet des paroles. Le serveur l'analyse en mémoire sans
  /// jamais l'écrire en base (voir `apps/vigie/services.py`).
  Future<AnalyseVigie> analyserTranscription(String texte) async {
    final json = await _api.post('/vigie/analyser/', corps: {'texte': texte});
    return AnalyseVigie.depuisJson(json);
  }

  /// Envoie le résultat d'une session : uniquement les codes des signaux
  /// détectés, jamais les mots entendus.
  Future<SessionVigie> enregistrerSession({
    required int dureeSecondes,
    required List<String> codesSignaux,
    String numero = '',
  }) async {
    final json = await _api.post(
      '/vigie/sessions/',
      corps: {
        'duree_secondes': dureeSecondes,
        'signaux': codesSignaux,
        'numero': numero,
      },
    );
    return SessionVigie.depuisJson(json);
  }
}