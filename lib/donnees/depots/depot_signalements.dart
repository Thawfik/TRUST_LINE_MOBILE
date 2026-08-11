import '../../core/client_api.dart';
import '../modeles/page_resultats.dart';
import '../modeles/signalement.dart';

/// Signalement communautaire et suivi de sa modération.
class DepotSignalements {
  final ClientApi _api;

  const DepotSignalements(this._api);

  /// Envoie un signalement. Le déclarant est l'appareil : aucune identité
  /// personnelle n'est transmise.
  Future<AccuseSignalement> creer({
    required TypeCible type,
    required String cible,
    required CategorieArnaque categorie,
    String commentaire = '',
    int? montantPerdu,
  }) async {
    final json = await _api.post(
      '/signalements/',
      corps: {
        'type_cible': type.code,
        'cible': cible,
        'categorie': categorie.code,
        'commentaire': commentaire,
        'montant_perdu': ?montantPerdu,
      },
    );
    return AccuseSignalement.depuisJson(json);
  }

  /// Signalements envoyés depuis cet appareil, avec leur statut de modération.
  Future<PageResultats<Signalement>> mesSignalements({int page = 1}) async {
    final json = await _api.get('/signalements/mes/', parametres: {'page': page});
    return PageResultats.depuisJson(json, Signalement.depuisJson);
  }
}