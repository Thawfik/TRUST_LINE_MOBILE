import 'package:dio/dio.dart';

/// Nature d'un échec d'appel API, pour choisir le bon message et la bonne action.
enum TypeErreur {
  /// Pas de réseau, serveur injoignable.
  reseau,

  /// Le serveur a mis trop de temps à répondre.
  delai,

  /// Données refusées (400/422) — les détails sont dans [ErreurApi.champs].
  validation,

  /// Ressource inexistante (404).
  introuvable,

  /// Trop de requêtes (429).
  tropDeRequetes,

  /// Erreur côté serveur (5xx).
  serveur,

  /// Tout le reste.
  inconnue,
}

/// Erreur d'API déjà traduite pour l'utilisateur.
///
/// Les écrans n'ont jamais à manipuler un [DioException] : ils affichent
/// [message] et, si [estRecuperable], proposent un bouton « Réessayer ».
class ErreurApi implements Exception {
  final TypeErreur type;
  final String message;

  /// Erreurs de validation par champ, telles que renvoyées par DRF.
  final Map<String, List<String>> champs;

  const ErreurApi(this.type, this.message, {this.champs = const {}});

  bool get estRecuperable =>
      type == TypeErreur.reseau ||
      type == TypeErreur.delai ||
      type == TypeErreur.serveur;

  /// Première erreur de validation, prête à être affichée sous un champ.
  String? get premierDetail =>
      champs.values.where((l) => l.isNotEmpty).map((l) => l.first).firstOrNull;

  @override
  String toString() => message;

  /// Traduit une exception Dio en erreur métier compréhensible.
  factory ErreurApi.depuisDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ErreurApi(
          TypeErreur.delai,
          'Le serveur met trop de temps à répondre. Vérifiez votre connexion '
              'et réessayez.',
        );
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
        return const ErreurApi(
          TypeErreur.reseau,
          'Impossible de joindre Trustline. Vérifiez votre connexion Internet.',
        );
      case DioExceptionType.badCertificate:
        return const ErreurApi(
          TypeErreur.reseau,
          'Connexion sécurisée refusée par le serveur.',
        );
      case DioExceptionType.cancel:
        return const ErreurApi(TypeErreur.inconnue, 'Requête annulée.');
      case DioExceptionType.badResponse:
        return _depuisReponse(e.response);
    }
  }

  static ErreurApi _depuisReponse(Response<dynamic>? reponse) {
    final code = reponse?.statusCode ?? 0;
    final corps = reponse?.data;

    if (code == 404) {
      return const ErreurApi(
        TypeErreur.introuvable,
        'Cette ressource n\'existe pas ou plus.',
      );
    }
    if (code == 429) {
      return const ErreurApi(
        TypeErreur.tropDeRequetes,
        'Trop de vérifications en peu de temps. Patientez une minute.',
      );
    }
    if (code >= 500) {
      return const ErreurApi(
        TypeErreur.serveur,
        'Le service rencontre un incident. Réessayez dans un instant.',
      );
    }

    final champs = _extraireChamps(corps);
    return ErreurApi(
      TypeErreur.validation,
      _messageValidation(corps, champs),
      champs: champs,
    );
  }

  static Map<String, List<String>> _extraireChamps(dynamic corps) {
    if (corps is! Map) return const {};
    final resultat = <String, List<String>>{};
    corps.forEach((cle, valeur) {
      if (valeur is List) {
        resultat['$cle'] = valeur.map((v) => '$v').toList();
      } else if (valeur is String) {
        resultat['$cle'] = [valeur];
      }
    });
    return resultat;
  }

  static String _messageValidation(
    dynamic corps,
    Map<String, List<String>> champs,
  ) {
    if (corps is Map && corps['detail'] is String) return corps['detail'];
    final premier =
        champs.values.where((l) => l.isNotEmpty).map((l) => l.first).firstOrNull;
    return premier ?? 'Les données envoyées ont été refusées.';
  }
}

extension _PremierOuNul<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}