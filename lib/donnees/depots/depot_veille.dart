import '../../core/client_api.dart';
import '../modeles/json.dart' as j;
import '../modeles/veille.dart';

/// Contenus éditoriaux servis par le backend : campagnes et conseils.
class DepotVeille {
  final ClientApi _api;

  const DepotVeille(this._api);

  Future<List<Alerte>> alertes() async {
    final json = await _api.get('/alertes/');
    return j.listeObjets(json['results'], Alerte.depuisJson);
  }

  Future<List<Conseil>> conseils() async {
    final liste = await _api.getListe('/conseils/');
    return liste
        .whereType<Map>()
        .map((e) => Conseil.depuisJson(j.objet(e)))
        .toList();
  }
}