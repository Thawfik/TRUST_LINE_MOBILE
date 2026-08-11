import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trust_line/theme/palette.dart';
import 'package:trust_line/theme/theme.dart';
import 'package:trust_line/ui/composants/carte.dart';

/// Place les cartes dans une liste défilante — le contexte où la hauteur
/// disponible est infinie, et où une mise en page fautive casse.
Widget _dansUneListe(List<Widget> cartes) => MaterialApp(
      theme: ThemeTrust.clair,
      home: Scaffold(
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: cartes,
        ),
      ),
    );

Carte _carteAvecRail({Color rail = Palette.danger}) => Carte(
      rail: rail,
      enfant: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Campagne « faux dépôt Mobile Money »'),
          SizedBox(height: 6),
          Text(
            'Vague de SMS annonçant un dépôt reçu par erreur, suivie d\'un '
            'appel demandant de renvoyer la somme.',
          ),
        ],
      ),
    );

void main() {
  group('Carte avec rail de couleur', () {
    testWidgets('se pose sans erreur de layout dans une liste défilante',
        (tester) async {
      // Régression : un Row en CrossAxisAlignment.stretch imposait une hauteur
      // infinie à ses enfants dans une liste, laissant l'écran blanc à partir
      // de la première carte à rail.
      await tester.pumpWidget(
        _dansUneListe([
          for (var i = 0; i < 12; i++) ...[
            _carteAvecRail(),
            const SizedBox(height: 12),
          ],
        ]),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(Carte), findsWidgets);
    });

    testWidgets('reste visible et cliquable après défilement', (tester) async {
      var appuis = 0;
      await tester.pumpWidget(
        _dansUneListe([
          for (var i = 0; i < 20; i++) ...[
            Carte(
              rail: Palette.suspect,
              onTap: () => appuis++,
              enfant: Text('Vérification $i'),
            ),
            const SizedBox(height: 12),
          ],
        ]),
      );

      await tester.fling(find.byType(ListView), const Offset(0, -600), 1000);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Une carte sans taille ne peut pas être touchée : l'appui prouve
      // qu'elle a bien été mise en page.
      await tester.tap(find.byType(Carte).first);
      await tester.pump();
      expect(appuis, 1);
    });

    testWidgets('la carte à rail garde la hauteur de son contenu',
        (tester) async {
      await tester.pumpWidget(
        _dansUneListe([_carteAvecRail(), Carte(enfant: const Text('Sans rail'))]),
      );
      await tester.pumpAndSettle();

      final hauteur = tester.getSize(find.byType(Carte).first).height;
      expect(hauteur, greaterThan(0));
      expect(hauteur, lessThan(400)); // et surtout pas infinie
    });
  });
}