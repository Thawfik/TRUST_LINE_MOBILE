import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'config.dart';
import 'erreurs.dart';
import 'identite_appareil.dart';

/// Client HTTP unique de l'application.
///
/// Il centralise trois choses que les écrans n'ont plus à connaître :
/// l'URL de base, l'en-tête d'identité anonyme `X-Device-Id`, et la traduction
/// des pannes réseau en [ErreurApi] lisibles.
class ClientApi {
  final Dio _dio;
  final IdentiteAppareil identite;

  ClientApi(this.identite, {Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: Config.urlApi,
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 20),
                sendTimeout: const Duration(seconds: 20),
                headers: {'Accept': 'application/json'},
                // On veut nos propres erreurs typées, pas des exceptions brutes
                // pour les statuts applicatifs.
                validateStatus: (statut) => statut != null && statut < 400,
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.headers['X-Device-Id'] = await identite.identifiant();
          options.headers['X-App-Version'] = Config.versionApp;
          handler.next(options);
        },
      ),
    );
    if (kDebugMode) {
      _dio.interceptors.add(
        LogInterceptor(requestBody: true, responseBody: false),
      );
    }
  }

  String get urlBase => _dio.options.baseUrl;

  Future<Map<String, dynamic>> get(
    String chemin, {
    Map<String, dynamic>? parametres,
  }) async {
    final reponse = await _executer(
      () => _dio.get<dynamic>(chemin, queryParameters: parametres),
    );
    return _enObjet(reponse.data);
  }

  /// GET dont la réponse est une liste JSON nue (endpoints non paginés).
  Future<List<dynamic>> getListe(
    String chemin, {
    Map<String, dynamic>? parametres,
  }) async {
    final reponse = await _executer(
      () => _dio.get<dynamic>(chemin, queryParameters: parametres),
    );
    final data = reponse.data;
    if (data is List) return data;
    // Certains endpoints restent paginés : on accepte les deux formes.
    if (data is Map && data['results'] is List) return data['results'] as List;
    return const [];
  }

  Future<Map<String, dynamic>> post(
    String chemin, {
    Object? corps,
    Map<String, dynamic>? parametres,
  }) async {
    final reponse = await _executer(
      () => _dio.post<dynamic>(
        chemin,
        data: corps,
        queryParameters: parametres,
      ),
    );
    return _enObjet(reponse.data);
  }

  Future<Map<String, dynamic>> delete(String chemin) async {
    final reponse = await _executer(() => _dio.delete<dynamic>(chemin));
    return _enObjet(reponse.data);
  }

  Future<Response<dynamic>> _executer(
    Future<Response<dynamic>> Function() appel,
  ) async {
    try {
      return await appel();
    } on DioException catch (e) {
      throw ErreurApi.depuisDio(e);
    } catch (e) {
      throw ErreurApi(TypeErreur.inconnue, 'Erreur inattendue : $e');
    }
  }

  static Map<String, dynamic> _enObjet(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data == null || (data is String && data.isEmpty)) return const {};
    if (data is Map) return Map<String, dynamic>.from(data);
    return {'data': data};
  }
}