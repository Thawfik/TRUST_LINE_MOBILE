import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/client_api.dart';
import '../core/consentement_vigie.dart';
import '../core/filtrage_appels.dart';
import '../core/identite_appareil.dart';
import '../donnees/depots/depot_analyse.dart';
import '../donnees/depots/depot_appareil.dart';
import '../donnees/depots/depot_historique.dart';
import '../donnees/depots/depot_signalements.dart';
import '../donnees/depots/depot_veille.dart';
import '../donnees/depots/depot_vigie.dart';
import '../donnees/modeles/historique.dart';
import '../donnees/modeles/page_resultats.dart';
import '../donnees/modeles/profil.dart';
import '../donnees/modeles/signalement.dart';
import '../donnees/modeles/veille.dart';
import '../donnees/modeles/verdict.dart';
import '../donnees/modeles/vigie.dart';

// --- Socle ----------------------------------------------------------------

/// Injecté au démarrage dans `main()` : l'identité est déjà chargée quand
/// l'arbre de widgets se construit, aucun écran n'a donc à l'attendre.
final identiteProvider = Provider<IdentiteAppareil>(
  (ref) => throw UnimplementedError('identiteProvider doit être surchargé'),
);

final clientApiProvider = Provider<ClientApi>(
  (ref) => ClientApi(ref.watch(identiteProvider)),
);

/// Surchargé au démarrage comme [identiteProvider] : le Mode Vigie doit
/// connaître le choix de l'utilisateur avant d'écouter quoi que ce soit.
final consentementVigieProvider = Provider<ConsentementVigie>(
  (ref) => throw UnimplementedError('consentementVigieProvider doit être surchargé'),
);

/// Filtrage d'appels natif. Passe par un provider pour que les tests puissent
/// simuler un appel entrant sans dépendre d'Android.
final filtrageAppelsProvider = Provider<FiltrageAppels>(
  (ref) => FiltrageAppels.instance,
);

// --- Dépôts ---------------------------------------------------------------

final depotAppareilProvider =
    Provider((ref) => DepotAppareil(ref.watch(clientApiProvider)));
final depotAnalyseProvider =
    Provider((ref) => DepotAnalyse(ref.watch(clientApiProvider)));
final depotSignalementsProvider =
    Provider((ref) => DepotSignalements(ref.watch(clientApiProvider)));
final depotHistoriqueProvider =
    Provider((ref) => DepotHistorique(ref.watch(clientApiProvider)));
final depotVeilleProvider =
    Provider((ref) => DepotVeille(ref.watch(clientApiProvider)));
final depotVigieProvider =
    Provider((ref) => DepotVigie(ref.watch(clientApiProvider)));

// --- Lectures simples -----------------------------------------------------

/// Enregistrement de l'appareil, joué une fois au démarrage.
final enregistrementProvider = FutureProvider<ProfilAppareil>(
  (ref) => ref.watch(depotAppareilProvider).enregistrer(),
);

final accueilProvider = FutureProvider<DonneesAccueil>(
  (ref) => ref.watch(depotAppareilProvider).accueil(),
);

final profilProvider = FutureProvider<ProfilAppareil>(
  (ref) => ref.watch(depotAppareilProvider).profil(),
);

final alertesProvider = FutureProvider<List<Alerte>>(
  (ref) => ref.watch(depotVeilleProvider).alertes(),
);

final conseilsProvider = FutureProvider<List<Conseil>>(
  (ref) => ref.watch(depotVeilleProvider).conseils(),
);

/// Le catalogue change rarement : on le garde en cache tant que l'app tourne.
final catalogueVigieProvider = FutureProvider<CatalogueVigie>((ref) {
  ref.keepAlive();
  return ref.watch(depotVigieProvider).catalogue();
});

final mesSignalementsProvider = FutureProvider<PageResultats<Signalement>>(
  (ref) => ref.watch(depotSignalementsProvider).mesSignalements(),
);

// --- Historique paginé ----------------------------------------------------

/// Filtre actif de l'écran Historique.
final filtreHistoriqueProvider = StateProvider<TypeVerification?>((ref) => null);

/// État affiché par l'écran Historique : la page courante et de quoi charger
/// la suivante.
class EtatHistorique {
  final List<Verification> elements;
  final int total;
  final bool aSuivante;
  final bool chargementSuite;

  const EtatHistorique({
    required this.elements,
    required this.total,
    required this.aSuivante,
    this.chargementSuite = false,
  });

  EtatHistorique copieAvec({
    List<Verification>? elements,
    int? total,
    bool? aSuivante,
    bool? chargementSuite,
  }) =>
      EtatHistorique(
        elements: elements ?? this.elements,
        total: total ?? this.total,
        aSuivante: aSuivante ?? this.aSuivante,
        chargementSuite: chargementSuite ?? this.chargementSuite,
      );
}

class HistoriqueNotifier extends AsyncNotifier<EtatHistorique> {
  int _page = 1;

  @override
  Future<EtatHistorique> build() async {
    final filtre = ref.watch(filtreHistoriqueProvider);
    _page = 1;
    final page = await ref
        .watch(depotHistoriqueProvider)
        .liste(page: 1, type: filtre);
    return EtatHistorique(
      elements: page.elements,
      total: page.total,
      aSuivante: page.aSuivante,
    );
  }

  /// Charge la page suivante et l'ajoute à la liste déjà affichée.
  Future<void> chargerSuite() async {
    final courant = state.valueOrNull;
    if (courant == null || !courant.aSuivante || courant.chargementSuite) return;

    state = AsyncData(courant.copieAvec(chargementSuite: true));
    try {
      final suivante = await ref.read(depotHistoriqueProvider).liste(
            page: _page + 1,
            type: ref.read(filtreHistoriqueProvider),
          );
      _page += 1;
      state = AsyncData(
        courant.copieAvec(
          elements: [...courant.elements, ...suivante.elements],
          total: suivante.total,
          aSuivante: suivante.aSuivante,
          chargementSuite: false,
        ),
      );
    } catch (_) {
      // On garde la liste déjà affichée : seul le chargement de la suite échoue.
      state = AsyncData(courant.copieAvec(chargementSuite: false));
      rethrow;
    }
  }

  Future<void> rafraichir() async {
    ref.invalidateSelf();
    await future;
  }

  /// Supprime une entrée, en la retirant immédiatement de la liste.
  Future<void> supprimer(Verification verification) async {
    final courant = state.valueOrNull;
    if (courant != null) {
      state = AsyncData(
        courant.copieAvec(
          elements:
              courant.elements.where((e) => e.id != verification.id).toList(),
          total: (courant.total - 1).clamp(0, 1 << 31),
        ),
      );
    }
    try {
      await ref.read(depotHistoriqueProvider).supprimer(verification.id);
      _invaliderCompteurs();
    } catch (_) {
      // Échec côté serveur : on remet la liste dans son état réel.
      ref.invalidateSelf();
      rethrow;
    }
  }

  Future<int> vider() async {
    final supprimes = await ref.read(depotHistoriqueProvider).vider();
    ref.invalidateSelf();
    _invaliderCompteurs();
    return supprimes;
  }

  void _invaliderCompteurs() {
    ref.invalidate(accueilProvider);
    ref.invalidate(profilProvider);
  }
}

final historiqueProvider =
    AsyncNotifierProvider<HistoriqueNotifier, EtatHistorique>(
  HistoriqueNotifier.new,
);