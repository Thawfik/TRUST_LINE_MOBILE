import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Identité anonyme de l'installation.
///
/// L'application ne demande ni compte, ni numéro, ni carnet d'adresses : au
/// premier lancement elle tire un UUID aléatoire, le garde sur le téléphone et
/// l'envoie dans l'en-tête `X-Device-Id`. C'est le seul lien entre l'appareil
/// et son historique côté serveur.
class IdentiteAppareil {
  static const _cle = 'trustline.device_id';

  final SharedPreferences _preferences;
  String? _identifiant;

  IdentiteAppareil(this._preferences);

  static Future<IdentiteAppareil> charger() async {
    final prefs = await SharedPreferences.getInstance();
    final identite = IdentiteAppareil(prefs);
    await identite.identifiant();
    return identite;
  }

  /// Renvoie l'identifiant, en le créant au premier appel.
  Future<String> identifiant() async {
    final enMemoire = _identifiant;
    if (enMemoire != null) return enMemoire;

    var stocke = _preferences.getString(_cle);
    if (stocke == null || !_estUuidValide(stocke)) {
      stocke = _genererUuidV4();
      await _preferences.setString(_cle, stocke);
    }
    _identifiant = stocke;
    return stocke;
  }

  /// Identifiant déjà chargé, ou `null` si [identifiant] n'a pas encore tourné.
  String? get identifiantSynchrone => _identifiant;

  /// Repart de zéro : nouvel identifiant, l'historique serveur précédent
  /// devient inatteignable. Exposé dans l'écran Profil.
  Future<String> reinitialiser() async {
    final nouveau = _genererUuidV4();
    await _preferences.setString(_cle, nouveau);
    _identifiant = nouveau;
    return nouveau;
  }

  // -- Génération ----------------------------------------------------------

  static final Random _aleatoire = Random.secure();

  /// UUID v4 conforme à la RFC 4122, sans dépendance supplémentaire.
  static String _genererUuidV4() {
    final octets = List<int>.generate(16, (_) => _aleatoire.nextInt(256));
    octets[6] = (octets[6] & 0x0f) | 0x40; // version 4
    octets[8] = (octets[8] & 0x3f) | 0x80; // variante RFC 4122

    final hexa = octets
        .map((o) => o.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hexa.substring(0, 8)}-${hexa.substring(8, 12)}-'
        '${hexa.substring(12, 16)}-${hexa.substring(16, 20)}-'
        '${hexa.substring(20)}';
  }

  static final RegExp _motifUuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static bool _estUuidValide(String valeur) => _motifUuid.hasMatch(valeur);
}