import 'json.dart' as j;

/// Une page de résultats renvoyée par la pagination DRF.
class PageResultats<T> {
  final List<T> elements;
  final int total;
  final bool aSuivante;

  const PageResultats({
    required this.elements,
    required this.total,
    required this.aSuivante,
  });

  static PageResultats<T> depuisJson<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) depuis,
  ) =>
      PageResultats(
        elements: j.listeObjets(json['results'], depuis),
        total: j.entier(json['count']),
        aSuivante: j.texteOuNul(json['next']) != null,
      );

  static PageResultats<T> vide<T>() =>
      PageResultats(elements: const [], total: 0, aSuivante: false);
}