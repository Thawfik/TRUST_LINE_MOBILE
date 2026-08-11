/// Petits lecteurs JSON tolérants.
///
/// Le backend est la source de vérité, mais un champ ajouté, renommé ou nul ne
/// doit jamais faire planter un écran : chaque lecteur retombe sur une valeur
/// neutre.
library;

Map<String, dynamic> objet(Object? valeur) =>
    valeur is Map ? Map<String, dynamic>.from(valeur) : <String, dynamic>{};

String texte(Object? valeur, {String defaut = ''}) =>
    valeur == null ? defaut : '$valeur';

String? texteOuNul(Object? valeur) {
  if (valeur == null) return null;
  final v = '$valeur'.trim();
  return v.isEmpty ? null : v;
}

int entier(Object? valeur, {int defaut = 0}) {
  if (valeur is int) return valeur;
  if (valeur is num) return valeur.round();
  return int.tryParse('$valeur') ?? defaut;
}

int? entierOuNul(Object? valeur) {
  if (valeur == null) return null;
  if (valeur is int) return valeur;
  if (valeur is num) return valeur.round();
  return int.tryParse('$valeur');
}

double reel(Object? valeur, {double defaut = 0}) {
  if (valeur is double) return valeur;
  if (valeur is num) return valeur.toDouble();
  return double.tryParse('$valeur') ?? defaut;
}

bool booleen(Object? valeur, {bool defaut = false}) {
  if (valeur is bool) return valeur;
  if (valeur is num) return valeur != 0;
  final v = '$valeur'.toLowerCase();
  if (v == 'true') return true;
  if (v == 'false') return false;
  return defaut;
}

DateTime? dateOuNul(Object? valeur) {
  if (valeur == null) return null;
  return DateTime.tryParse('$valeur')?.toLocal();
}

DateTime date(Object? valeur) => dateOuNul(valeur) ?? DateTime.now();

List<String> listeTextes(Object? valeur) => valeur is List
    ? valeur.map((e) => '$e').where((e) => e.isNotEmpty).toList()
    : const [];

List<T> listeObjets<T>(Object? valeur, T Function(Map<String, dynamic>) depuis) =>
    valeur is List
        ? valeur.whereType<Map>().map((e) => depuis(objet(e))).toList()
        : const [];