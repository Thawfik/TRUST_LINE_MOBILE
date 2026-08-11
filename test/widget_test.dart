import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trust_line/donnees/modeles/niveau_risque.dart';
import 'package:trust_line/donnees/modeles/verdict.dart';
import 'package:trust_line/theme/theme.dart';
import 'package:trust_line/ui/composants/badges.dart';
import 'package:trust_line/ui/ecrans/resultat.dart';

/// Verdict de test, dans la forme exacte renvoyée par l'API.
Verdict _verdictArnaque() => Verdict.depuisJson(
      const {
        'score': 85,
        'niveau_risque': 'eleve',
        'indices': [
          {
            'code': 'demande_otp_pin',
            'libelle': 'Demande d\'un code OTP / PIN.',
            'poids': 45,
            'detail': 'Aucun service légitime ne demande votre code.',
            'categorie': 'demande_otp_pin',
          },
          {
            'code': 'promesse_gain',
            'libelle': 'Promesse de gain / faux concours.',
            'poids': 30,
            'detail': 'On ne gagne pas à une loterie non jouée.',
            'categorie': 'faux_concours',
          },
        ],
        'recommandation': 'Danger élevé.',
        'explication': 'Ce contenu combine plusieurs techniques de manipulation.',
        'action_recommandee': 'Ne répondez pas, ne composez aucun code.',
        'categories': ['demande_otp_pin', 'faux_concours'],
        'confiance': 0.73,
        'duree_ms': 12,
      },
      type: TypeVerification.message,
      cible: 'Felicitations, envoyez votre code OTP',
    );

Widget _enveloppe(Widget enfant) =>
    MaterialApp(theme: ThemeTrust.clair, home: enfant);

/// L'écran de résultat est long : on teste sur une fenêtre haute pour que tous
/// les blocs soient rendus sans avoir à faire défiler.
Future<void> _afficherResultat(WidgetTester tester, Verdict verdict) async {
  tester.view.physicalSize = const Size(1080, 4200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(_enveloppe(EcranResultat(verdict: verdict)));
  await tester.pumpAndSettle();
}

void main() {
  group('Lecture du verdict de l\'API', () {
    test('les indices structurés sont conservés tels quels', () {
      final verdict = _verdictArnaque();

      expect(verdict.score, 85);
      expect(verdict.niveau, NiveauRisque.eleve);
      expect(verdict.indices, hasLength(2));
      expect(verdict.indices.first.poids, 45);
      expect(verdict.indices.first.detail, isNotEmpty);
    });

    test('un champ manquant ne fait pas planter la lecture', () {
      final verdict = Verdict.depuisJson(
        const {'score': 10},
        type: TypeVerification.lien,
        cible: 'exemple.tg',
      );

      expect(verdict.score, 10);
      // Sans niveau explicite on ne suppose pas « faible » : mieux vaut un
      // verdict non concluant qu'un risque minimisé par erreur.
      expect(verdict.niveau, NiveauRisque.inconnu);
      expect(verdict.indices, isEmpty);
      expect(verdict.explication, '');
    });

    test('un niveau de risque inconnu du client reste lisible', () {
      final verdict = Verdict.depuisJson(
        const {'score': 50, 'niveau_risque': 'critique_v2'},
        type: TypeVerification.numero,
        cible: '90112233',
      );

      expect(verdict.niveau, NiveauRisque.inconnu);
    });
  });

  testWidgets(
    'l\'écran de résultat affiche le score, le verdict et chaque indice',
    (tester) async {
      await _afficherResultat(tester, _verdictArnaque());

      expect(find.byType(BadgeVerdict), findsWidgets);
      expect(find.text('RISQUE ÉLEVÉ'), findsOneWidget);
      expect(find.textContaining('code OTP / PIN'), findsOneWidget);
      expect(find.textContaining('Promesse de gain'), findsOneWidget);
      // Le geste à faire est toujours présent.
      expect(
        find.textContaining('Ne répondez pas'),
        findsOneWidget,
      );
    },
  );

  testWidgets('un indice se déplie pour montrer son explication',
      (tester) async {
    await _afficherResultat(tester, _verdictArnaque());

    expect(find.textContaining('Aucun service légitime'), findsNothing);

    await tester.tap(find.textContaining('code OTP / PIN'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Aucun service légitime'), findsOneWidget);
  });
}