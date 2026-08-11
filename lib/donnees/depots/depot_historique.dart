import '../../core/client_api.dart';
import '../modeles/historique.dart';
import '../modeles/page_resultats.dart';
import '../modeles/verdict.dart';

/// Historique des vérifications, stocké côté serveur par appareil.
class DepotHistorique {
  final ClientApi _api;

  const DepotHistorique(this._api);

  Future<PageResultats<Verification>> liste({
    int page = 1,
    TypeVerification? type,
  }) async {
    final json = await _api.get(
      '/historique/',
      parametres: {
        'page': page,
        if (type != null) 'type': type.name,
      },
    );
    return PageResultats.depuisJson(json, Verification.depuisJson);
  }

  Future<void> supprimer(int id) => _api.delete('/historique/$id/');

  /// Efface tout l'historique de l'appareil. Renvoie le nombre d'entrées ôtées.
  Future<int> vider() async {
    final json = await _api.delete('/historique/vider/');
    final supprimes = json['supprimes'];
    return supprimes is int ? supprimes : 0;
  }
}