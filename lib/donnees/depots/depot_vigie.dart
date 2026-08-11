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