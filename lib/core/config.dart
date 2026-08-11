import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// Configuration d'exécution de l'application.
///
/// L'URL de l'API se surcharge au build sans toucher au code :
/// `flutter run --dart-define=API_URL=https://api.trustline.tg/api`
class Config {
  const Config._();

  static const String versionApp = '2.0.0';

  /// Valeur fournie au build ; vide = on déduit l'hôte de la plateforme.
  static const String _urlFournie = String.fromEnvironment('API_URL');

  /// Racine de l'API Trustline, terminée sans slash.
  static String get urlApi {
    if (_urlFournie.isNotEmpty) return _sansSlashFinal(_urlFournie);
    return _sansSlashFinal(_urlParDefaut);
  }

  /// Un téléphone Android physique atteint le PC par son adresse sur le
  /// réseau local ; partout ailleurs (iOS, bureau, web) c'est bien localhost.
  static String get _urlParDefaut {
    if (kIsWeb) return 'http://127.0.0.1:8000/api';
    try {
      if (Platform.isAndroid) return 'http://10.127.93.86:8000/api';
    } catch (_) {
      // Platform indisponible : on retombe sur localhost.
    }
    return 'http://127.0.0.1:8000/api';
  }

  /// Plateforme déclarée au backend lors de l'enregistrement de l'appareil.
  static String get plateforme {
    if (kIsWeb) return 'web';
    try {
      if (Platform.isAndroid) return 'android';
      if (Platform.isIOS) return 'ios';
    } catch (_) {
      // Ignoré : on reste sur "autre".
    }
    return 'autre';
  }

  static String _sansSlashFinal(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}