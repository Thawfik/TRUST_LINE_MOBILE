import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Accès au filtrage d'appels natif (Android `CallScreeningService`).
///
/// Permet à l'application de connaître le numéro d'un appel entrant sans que
/// l'utilisateur ait à le recopier. Sur les plateformes qui ne le proposent
/// pas — iOS, bureau, web, ou Android antérieur à 10 — tout se comporte comme
/// si le filtrage était simplement indisponible, et l'écran retombe sur la
/// saisie manuelle.
class FiltrageAppels {
  static const _methodes = MethodChannel('trustline/appel_entrant');
  static const _flux = EventChannel('trustline/appel_entrant/flux');

  const FiltrageAppels._();

  static const instance = FiltrageAppels._();

  bool get _plateformeCompatible =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Vrai si l'appareil sait filtrer les appels (Android 10 ou plus récent).
  Future<bool> estPrisEnCharge() => _demander<bool>('estPrisEnCharge');

  /// Vrai si l'utilisateur a désigné Trustline comme filtre d'appels.
  Future<bool> filtrageActif() => _demander<bool>('filtrageActif');

  /// Ouvre la demande système. Renvoie faux si l'appareil ne sait pas faire.
  ///
  /// L'utilisateur peut accepter ou refuser : c'est son choix, pas le nôtre,
  /// et il faut donc revérifier [filtrageActif] plutôt que de supposer.
  Future<bool> demanderActivation() => _demander<bool>('demanderFiltrage');

  /// Numéro du dernier appel entrant, quand l'application s'ouvre alors que le
  /// téléphone sonne déjà. `null` s'il n'y en a pas ou s'il date trop.
  Future<String?> dernierNumero() async {
    if (!_plateformeCompatible) return null;
    try {
      return await _methodes.invokeMethod<String>('dernierNumero');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Oublie le numéro mémorisé, une fois qu'il a été vérifié.
  Future<void> oublierDernierNumero() async {
    if (!_plateformeCompatible) return;
    try {
      await _methodes.invokeMethod<void>('oublierDernierNumero');
    } on PlatformException {
      // Rien à oublier : sans conséquence.
    } on MissingPluginException {
      // Idem.
    }
  }

  /// Les numéros entrants au fil de l'eau, tant que l'application est à
  /// l'écran. Flux vide sur les plateformes sans filtrage.
  Stream<String> get appelsEntrants {
    if (!_plateformeCompatible) return const Stream<String>.empty();
    return _flux
        .receiveBroadcastStream()
        .map((evenement) => evenement?.toString() ?? '')
        .where((numero) => numero.isNotEmpty)
        .handleError((_) {}); // un canal indisponible ne doit rien casser
  }

  Future<bool> _demander<T>(String methode) async {
    if (!_plateformeCompatible) return false;
    try {
      return await _methodes.invokeMethod<bool>(methode) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      // Build natif antérieur à l'ajout du service : on dégrade sans planter.
      return false;
    }
  }
}