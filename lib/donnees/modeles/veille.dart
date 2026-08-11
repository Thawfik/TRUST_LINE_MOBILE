import 'json.dart' as j;
import 'niveau_risque.dart';

/// Une campagne d'arnaque en cours, publiée par l'équipe de veille.
class Alerte {
  final int id;
  final String titre;
  final String description;
  final String recommandation;
  final NiveauRisque niveau;
  final String canal;
  final String canalLibelle;
  final String? categorieLibelle;
  final int nombreSignalements;
  final bool epinglee;
  final DateTime dateDebut;

  const Alerte({
    required this.id,
    required this.titre,
    required this.description,
    required this.recommandation,
    required this.niveau,
    required this.canal,
    required this.canalLibelle,
    required this.categorieLibelle,
    required this.nombreSignalements,
    required this.epinglee,
    required this.dateDebut,
  });

  factory Alerte.depuisJson(Map<String, dynamic> json) => Alerte(
        id: j.entier(json['id']),
        titre: j.texte(json['titre']),
        description: j.texte(json['description']),
        recommandation: j.texte(json['recommandation']),
        niveau: NiveauRisque.depuisApi(json['niveau_risque']),
        canal: j.texte(json['canal']),
        canalLibelle: j.texte(json['canal_libelle']),
        categorieLibelle: j.texteOuNul(json['categorie_libelle']),
        nombreSignalements: j.entier(json['nombre_signalements']),
        epinglee: j.booleen(json['epinglee']),
        dateDebut: j.date(json['date_debut']),
      );
}

/// Une fiche de prévention affichée dans « Conseils de sécurité ».
class Conseil {
  final int id;
  final String titre;
  final String resume;
  final List<String> points;

  /// Nom d'icône logique choisi côté back-office (voir `IconesConseil`).
  final String icone;

  const Conseil({
    required this.id,
    required this.titre,
    required this.resume,
    required this.points,
    required this.icone,
  });

  factory Conseil.depuisJson(Map<String, dynamic> json) => Conseil(
        id: j.entier(json['id']),
        titre: j.texte(json['titre']),
        resume: j.texte(json['resume']),
        points: j.listeTextes(json['points']),
        icone: j.texte(json['icone'], defaut: 'shield'),
      );
}