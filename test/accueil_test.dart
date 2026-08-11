import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:trust_line/donnees/depots/depot_appareil.dart';
import 'package:trust_line/donnees/modeles/profil.dart';
import 'package:trust_line/etat/fournisseurs.dart';
import 'package:trust_line/theme/theme.dart';
import 'package:trust_line/ui/composants/marque.dart';
import 'package:trust_line/ui/ecrans/accueil.dart';

/// Charge utile réaliste de `GET /api/accueil/`.
const _reponseAccueil = {
  'statistiques': {
    'verifications': 5,
    'menaces_detectees': 3,
    'signalements': 1,
    'signalements_valides': 0,
    'sessions_vigie': 1,
  },
  'communaute': {
    'signalements': 9,
    'numeros_suivis': 7,
    'analyses': 42,
    'numeros_risque_eleve': 2,
  },
  'alertes': [
    {
      'id': 1,
      'titre': 'Campagne « faux dépôt Mobile Money »',
      'description': 'Vague de SMS annonçant un dépôt reçu par erreur, suivie '
          'd\'un appel demandant de renvoyer la somme.',
      'recommandation': 'Vérifiez votre solde via le menu officiel.',
      'niveau_risque': 'eleve',
      'canal': 'mixte',
      'canal_libelle': 'Multicanal',
      'nombre_signalements': 340,
      'epinglee': true,
      'date_debut': '2026-08-10T08:00:00Z',
    },
    {
      'id': 2,
      'titre': 'Faux site de vérification de compte',
      'description': 'Un domaine imitant un service financier local collecte '
          'identifiants et codes PIN.',
      'recommandation': '',
      'niveau_risque': 'eleve',
      'canal': 'lien',
      'canal_libelle': 'Lien / site',
      'nombre_signalements': 118,
      'epinglee': false,
      'date_debut': '2026-08-09T08:00:00Z',
    },
  ],
  'conseil_du_jour': {
    'id': 1,
    'titre': 'Ne partagez jamais un code reçu par SMS',
    'resume': 'Aucun agent ne vous demandera votre code OTP ou votre PIN.',
    'points': ['Un code valide VOTRE opération, pas celle d\'un tiers.'],
    'icone': 'key',
  },
  'verifications_recentes': [
    {
      'id': 5,
      'type_verification': 'vigie',
      'type_libelle': 'Mode Vigie',
      'cible': 'Appel analysé — 3 signaux',
      'resume': 'Appel analysé — 3 signaux',
      'score': 90,
      'niveau_risque': 'eleve',
      'verdict': <String, dynamic>{},
      'date_verification': '2026-08-10T20:00:00Z',
    },
    {
      'id': 4,
      'type_verification': 'lien',
      'type_libelle': 'Lien',
      'cible': 'http://mixx-verification-tg.xyz/login',
      'resume': 'http://mixx-verification-tg.xyz/login',
      'score': 70,
      'niveau_risque': 'eleve',
      'verdict': <String, dynamic>{},
      'date_verification': '2026-08-10T19:00:00Z',
    },
    {
      'id': 3,
      'type_verification': 'message',
      'type_libelle': 'Message',
      'cible': 'Felicitations! Vous avez gagne 500000 FCFA',
      'resume': 'Felicitations! Vous avez gagne 500000 FCFA',
      'score': 100,
      'niveau_risque': 'eleve',
      'verdict': <String, dynamic>{},
      'date_verification': '2026-08-10T18:00:00Z',
    },
  ],
};

/// Dépôt de test : renvoie la charge utile sans toucher au réseau.
class _DepotAccueilFactice implements DepotAppareil {
  @override
  Future<DonneesAccueil> accueil() async =>
      DonneesAccueil.depuisJson(Map<String, dynamic>.from(_reponseAccueil));

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} non utilisé ici');
}

Widget _ecran() => ProviderScope(
      overrides: [
        depotAppareilProvider.overrideWithValue(_DepotAccueilFactice()),
      ],
      child: MaterialApp(
        theme: ThemeTrust.clair,
        home: const EcranAccueil(),
      ),
    );

void main() {
  // Les dates relatives sont formatées en français, comme dans main().
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('l\'accueil affiche toutes ses sections sans erreur de layout',
      (tester) async {
    await tester.pumpWidget(_ecran());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // L'enseigne porte la marque : l'écusson du logo et le mot TRUSTLINE.
    expect(find.byType(Ecusson), findsOneWidget);
    expect(find.byType(MotMarque), findsOneWidget);
    expect(find.text('Vous êtes protégé'), findsOneWidget);
    // Les compteurs viennent bien de l'API.
    expect(find.text('5'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('le défilement complet ne déclenche aucune exception',
      (tester) async {
    await tester.pumpWidget(_ecran());
    await tester.pumpAndSettle();

    // Régression : les cartes à rail (vérifications récentes, alertes)
    // cassaient la mise en page, laissant l'écran blanc à partir de là.
    for (var i = 0; i < 6; i++) {
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -500),
        1200,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'défilement n°$i');
    }

    // Le bas de l'écran est bien rendu, pas une zone blanche.
    expect(find.text('La communauté Trustline'), findsOneWidget);
    expect(find.textContaining('9'), findsWidgets);
  });

  testWidgets('tous les blocs alimentés par l\'API sont rendus', (tester) async {
    // Fenêtre haute : tout l'écran tient d'un coup. On vérifie ainsi la
    // présence simultanée de chaque bloc, là où un défilement section par
    // section recyclerait les précédentes.
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_ecran());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // Dernières vérifications — la section après laquelle l'écran devenait blanc.
    expect(find.textContaining('Appel analysé'), findsOneWidget);
    expect(find.textContaining('mixx-verification-tg.xyz'), findsOneWidget);
    // Puis les alertes, le conseil du jour et le bloc communauté.
    expect(find.textContaining('faux dépôt Mobile Money'), findsOneWidget);
    expect(find.text('Ne partagez jamais un code reçu par SMS'), findsOneWidget);
    expect(find.text('La communauté Trustline'), findsOneWidget);
  });
}