class Indice {
  final String regle;
  final String libelle;
  final int poids;
  final String detail;

  const Indice({
    required this.regle,
    required this.libelle,
    required this.poids,
    required this.detail,
  });

  factory Indice.fromJson(Map<String, dynamic> j) => Indice(
        regle: j['regle'] as String,
        libelle: (j['libelle'] ?? j['regle']) as String,
        poids: (j['poids'] ?? 0) as int,
        detail: (j['detail'] ?? '') as String,
      );
}
