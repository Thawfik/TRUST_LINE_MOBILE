import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trust_line/core/filtrage_appels.dart';
import 'package:trust_line/donnees/depots/depot_analyse.dart';
import 'package:trust_line/donnees/modeles/verdict.dart';
import 'package:trust_line/etat/fournisseurs.dart';
import 'package:trust_line/theme/theme.dart';
import 'package:trust_line/ui/ecrans/appel_entrant.dart';

/// Réponse type de `POST /api/numeros/verifier/` pour un numéro signalé.
const _reponseNumero = {
  'score': 88,
  'niveau_risque': 'eleve',
  'indices': [
    {
      'code': 'reputation_communautaire',
      'libelle': 'Cible déjà signalée par la communauté.',
      'poids': 40,
      'detail': '',
      'categorie': '',
    },
  ],
  'recommandation': 'Ne rappelez pas ce numéro.',
  'explication': 'Ce numéro cumule 12 signalements.',
  'action_recommandee': 'Raccrochez sans donner d\'information.',
  'categories': <String>[],
  'confiance': 0.9,
  'duree_ms': 12,
  'numero': '+22890000000',
  'numero_formate': '+228 90 00 00 00',
  'est_liste_blanche': false,
  'nombre_signalements': 12,
  'nombre_declarants': 9,
};

/// Filtrage d'appels simulé : aucune dépendance à Android.
class _FauxFiltrage implements FiltrageAppels {
  final bool prisEnCharge;
  final bool actif;
  final StreamController<String> _controleur = StreamController<String>();

  String? numeroEnAttente;
  bool activationDemandee = false;
  bool numeroOublie = false;

  _FauxFiltrage({
    this.prisEnCharge = true,
    this.actif = true,
    this.numeroEnAttente,
  });

  void sonner(String numero) => _controleur.add(numero);

  @override
  Future<bool> estPrisEnCharge() async => prisEnCharge;

  @override
  Future<bool> filtrageActif() async => actif;

  @override
  Future<bool> demanderActivation() async {
    activationDemandee = true;
    return true;
  }

  @override
  Future<String?> dernierNumero() async => numeroEnAttente;

  @override
  Future<void> oublierDernierNumero() async {
    numeroOublie = true;
    numeroEnAttente = null;
  }

  @override
  Stream<String> get appelsEntrants => _controleur.stream;
}

/// Dépôt d'analyse simulé : renvoie toujours le même verdict.
class _FauxDepotAnalyse implements DepotAnalyse {
  final List<String> numerosVerifies = [];

  @override
  Future<Verdict> verifierNumero(
    String numero, {
    bool contexteAppel = false,
  }) async {
    numerosVerifies.add(numero);
    return Verdict.depuisJson(
      Map<String, dynamic>.from(_reponseNumero),
      type: TypeVerification.appel,
      cible: numero,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('non utilisé par ce test');
}

Widget _ecran(_FauxFiltrage filtrage, _FauxDepotAnalyse analyse) => ProviderScope(
      overrides: [
        filtrageAppelsProvider.overrideWithValue(filtrage),
        depotAnalyseProvider.overrideWithValue(analyse),
        clientApiProvider.overrideWith(
          (ref) => throw StateError('aucun appel réseau attendu'),
        ),
      ],
      child: MaterialApp(
        theme: ThemeTrust.clair,
        home: const EcranAppelEntrant(),
      ),
    );

void main() {
  group('Vérification d\'un appel entrant', () {
    testWidgets('vérifie le numéro sans que l\'utilisateur le saisisse',
        (tester) async {
      final filtrage = _FauxFiltrage();
      final analyse = _FauxDepotAnalyse();

      await tester.pumpWidget(_ecran(filtrage, analyse));
      await tester.pumpAndSettle();

      // Écran d'attente : plus aucun champ de saisie.
      expect(find.text('Protection active'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      filtrage.sonner('+22890000000');
      await tester.pumpAndSettle();

      // Le numéro est parti en vérification tout seul…
      expect(analyse.numerosVerifies, ['+22890000000']);
      // …et le verdict s'affiche.
      expect(find.text('NUMÉRO DANGEREUX'), findsOneWidget);
      expect(find.text('+228 90 00 00 00'), findsOneWidget);
      // Le numéro ne reste pas côté natif une fois consommé.
      expect(filtrage.numeroOublie, isTrue);
    });

    testWidgets('rattrape un appel déjà en cours à l\'ouverture',
        (tester) async {
      // L'application est ouverte alors que le téléphone sonne déjà : le flux
      // n'émettra rien, seul le numéro mémorisé permet de rattraper l'appel.
      final filtrage = _FauxFiltrage(numeroEnAttente: '+22899887766');
      final analyse = _FauxDepotAnalyse();

      await tester.pumpWidget(_ecran(filtrage, analyse));
      await tester.pumpAndSettle();

      expect(analyse.numerosVerifies, ['+22899887766']);
      expect(find.text('NUMÉRO DANGEREUX'), findsOneWidget);
    });

    testWidgets('propose d\'activer l\'identification quand elle est possible',
        (tester) async {
      final filtrage = _FauxFiltrage(prisEnCharge: true, actif: false);

      await tester.pumpWidget(_ecran(filtrage, _FauxDepotAnalyse()));
      await tester.pumpAndSettle();

      expect(find.text('Ne recopiez plus les numéros'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      await tester.tap(find.text('Activer l\'identification'));
      await tester.pumpAndSettle();
      expect(filtrage.activationDemandee, isTrue);
    });

    testWidgets('retombe sur la saisie quand l\'appareil ne sait pas filtrer',
        (tester) async {
      final filtrage = _FauxFiltrage(prisEnCharge: false, actif: false);

      await tester.pumpWidget(_ecran(filtrage, _FauxDepotAnalyse()));
      await tester.pumpAndSettle();

      expect(find.text('Qui vous appelle ?'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(
        find.textContaining('ne permet pas à une application'),
        findsOneWidget,
      );
    });
  });
}