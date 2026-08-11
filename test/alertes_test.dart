import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:trust_line/donnees/modeles/niveau_risque.dart';
import 'package:trust_line/donnees/modeles/veille.dart';
import 'package:trust_line/etat/fournisseurs.dart';
import 'package:trust_line/theme/theme.dart';
import 'package:trust_line/ui/ecrans/alertes.dart';

/// Largeur d'un téléphone courant en pixels logiques (1080 physiques / 2.75).
/// C'est la contrainte réelle où le pied de carte débordait.
const _largeurTelephone = Size(393, 851);

Alerte _alerte({
  required String canalLibelle,
  int nombreSignalements = 340,
  bool epinglee = false,
  String recommandation = '',
}) =>
    Alerte(
      id: 1,
      titre: 'Campagne « faux dépôt Mobile Money »',
      description: 'Vague de SMS annonçant un dépôt reçu par erreur, suivie '
          'd\'un appel demandant de renvoyer la somme.',
      recommandation: recommandation,
      niveau: NiveauRisque.eleve,
      canal: 'mixte',
      canalLibelle: canalLibelle,
      categorieLibelle: null,
      nombreSignalements: nombreSignalements,
      epinglee: epinglee,
      dateDebut: DateTime.utc(2026, 8, 10, 8),
    );

Widget _ecran(List<Alerte> alertes) => ProviderScope(
      overrides: [
        alertesProvider.overrideWith((ref) async => alertes),
      ],
      child: MaterialApp(
        theme: ThemeTrust.clair,
        home: const EcranAlertes(),
      ),
    );

Future<void> _poser(WidgetTester tester, List<Alerte> alertes) async {
  tester.view.physicalSize = _largeurTelephone;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(_ecran(alertes));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('Pied de carte d\'une alerte', () {
    // Régression : métadonnées et bouton « J'y ai été confronté » tenaient sur
    // une seule Row. Le libellé du canal, en Expanded, se retrouvait avec une
    // largeur quasi nulle et s'affichait lettre par lettre à la verticale,
    // tout en faisant déborder la ligne de ~2 px.
    testWidgets('affiche le canal sans déborder ni s\'empiler',
        (tester) async {
      await _poser(tester, [_alerte(canalLibelle: 'Réseaux sociaux')]);

      expect(tester.takeException(), isNull);
      expect(find.text('Réseaux sociaux'), findsOneWidget);

      // Le libellé doit rester sur une seule ligne : une largeur inférieure à
      // sa hauteur trahirait l'empilement vertical d'un caractère par ligne.
      final canal = tester.getSize(find.text('Réseaux sociaux'));
      expect(canal.width, greaterThan(canal.height));
    });

    testWidgets('tient avec les libellés de canal les plus longs',
        (tester) async {
      await _poser(tester, [
        _alerte(canalLibelle: 'Multicanal', nombreSignalements: 340),
        _alerte(canalLibelle: 'Réseaux sociaux', nombreSignalements: 62),
        _alerte(canalLibelle: 'Lien / site', nombreSignalements: 118),
        _alerte(canalLibelle: 'SMS', nombreSignalements: 45),
      ]);

      expect(tester.takeException(), isNull);
    });

    testWidgets('tient aussi avec badge épinglé et encadré de conseil',
        (tester) async {
      await _poser(tester, [
        _alerte(
          canalLibelle: 'Multicanal',
          epinglee: true,
          recommandation: 'Vérifiez toujours votre solde réel via le menu '
              'officiel de votre opérateur avant tout renvoi.',
        ),
      ]);

      expect(tester.takeException(), isNull);
      expect(find.text('À LA UNE'), findsOneWidget);
    });
  });
}