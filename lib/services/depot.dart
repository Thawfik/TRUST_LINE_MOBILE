import 'package:flutter/foundation.dart';

import '../models/historique.dart';
import '../models/niveau_risque.dart';
import '../models/signalement.dart';
import 'donnees_mock.dart';

/// Dépôt en mémoire — remplace la persistance le temps du prototype.
/// Une fois le backend prêt, seules les méthodes de cette classe changent.
class Depot extends ChangeNotifier {
  Depot._();
  static final Depot instance = Depot._();

  final List<HistoriqueItem> _historique = List.of(DonneesMock.historique);
  final List<Signalement> _signalements = [];
  int _prochaineReference = 4821;

  List<HistoriqueItem> get historique =>
      List.unmodifiable(_historique..sort((a, b) => b.date.compareTo(a.date)));

  List<Signalement> get signalements => List.unmodifiable(_signalements);

  int get nbVerifications => _historique.length;
  int get nbMenacesBloquees =>
      _historique.where((h) => h.niveau == NiveauRisque.eleve).length;
  int get nbSignalements => _signalements.length;

  void ajouterHistorique(HistoriqueItem item) {
    _historique.insert(0, item);
    notifyListeners();
  }

  Future<Signalement> enregistrerSignalement({
    required TypeCible type,
    required String cible,
    required CategorieArnaque categorie,
    String? description,
    int? montantPerdu,
  }) async {
    await Future.delayed(const Duration(milliseconds: 700));
    final s = Signalement(
      reference: _prochaineReference++,
      type: type,
      cible: cible,
      categorie: categorie,
      description: description,
      montantPerdu: montantPerdu,
      date: DateTime.now(),
    );
    _signalements.insert(0, s);
    notifyListeners();
    return s;
  }
}
