import 'package:shared_preferences/shared_preferences.dart';

/// Consentement à l'analyse approfondie du Mode Vigie.
///
/// La détection par motifs tourne sur le téléphone et n'a besoin de rien. En
/// revanche, confronter l'appel au modèle entraîné suppose d'envoyer la
/// transcription au serveur : c'est un franchissement que l'utilisateur doit
/// accorder lui-même, en connaissance de cause, et pouvoir retirer.
///
/// Le choix est mémorisé pour ne pas être redemandé à chaque appel — un écran
/// de consentement qui revient sans cesse finit par être accepté sans être lu.
class ConsentementVigie {
  static const _cle = 'trustline.vigie.consentement_analyse_serveur';

  final SharedPreferences _preferences;

  const ConsentementVigie(this._preferences);

  static Future<ConsentementVigie> charger() async =>
      ConsentementVigie(await SharedPreferences.getInstance());

  /// `null` tant que la question n'a jamais été posée : l'appel du Mode Vigie
  /// ne doit alors ni envoyer la transcription, ni supposer un refus définitif.
  bool? get accorde => _preferences.getBool(_cle);

  bool get aRepondu => accorde != null;

  Future<void> accorder() => _preferences.setBool(_cle, true);

  Future<void> refuser() => _preferences.setBool(_cle, false);

  /// Efface la réponse : la question sera reposée au prochain appel. Utilisé
  /// par l'écran Profil pour revenir sur son choix.
  Future<void> reinitialiser() => _preferences.remove(_cle);
}