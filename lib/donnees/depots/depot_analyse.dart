import '../../core/client_api.dart';
import '../modeles/verdict.dart';

/// Les trois vérifications proposées à l'utilisateur.
///
/// Chaque appel renvoie un [Verdict] complet : le score, mais aussi les indices
/// qui l'expliquent. Le backend historise automatiquement l'analyse grâce à
/// l'en-tête `X-Device-Id` posé par le client.
class DepotAnalyse {
  final ClientApi _api;

  const DepotAnalyse(this._api);

  /// Vérifie la réputation d'un numéro.
  ///
  /// [contexteAppel] marque l'entrée d'historique comme « appel entrant »,
  /// utilisé par l'écran d'alerte d'appel.
  Future<Verdict> verifierNumero(
    String numero, {
    bool contexteAppel = false,
  }) async {
    final json = await _api.post(
      '/numeros/verifier/',
      corps: {'numero': numero},
      parametres: contexteAppel ? {'contexte': 'appel'} : null,
    );
    return Verdict.depuisJson(
      json,
      type: contexteAppel ? TypeVerification.appel : TypeVerification.numero,
      cible: numero,
    );
  }

  /// Analyse un SMS ou un message de messagerie.
  Future<Verdict> analyserMessage(
    String contenu, {
    String expediteur = '',
  }) async {
    final json = await _api.post(
      '/messages/analyser/',
      corps: {'contenu': contenu, 'expediteur': expediteur},
    );
    return Verdict.depuisJson(
      json,
      type: TypeVerification.message,
      cible: contenu,
    );
  }

  /// Analyse une adresse web.
  Future<Verdict> verifierLien(String url) async {
    final json = await _api.post('/liens/analyser/', corps: {'url': url});
    return Verdict.depuisJson(json, type: TypeVerification.lien, cible: url);
  }
}