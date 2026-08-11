import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../donnees/modeles/verdict.dart';
import '../theme/typographie.dart';
import '../ui/coque.dart';
import '../ui/ecrans/accueil.dart';
import '../ui/ecrans/alertes.dart';
import '../ui/ecrans/analyser_message.dart';
import '../ui/ecrans/appel_entrant.dart';
import '../ui/ecrans/conseils.dart';
import '../ui/ecrans/demarrage.dart';
import '../ui/ecrans/historique.dart';
import '../ui/ecrans/mes_signalements.dart';
import '../ui/ecrans/mode_vigie.dart';
import '../ui/ecrans/profil.dart';
import '../ui/ecrans/resultat.dart';
import '../ui/ecrans/signaler.dart';
import '../ui/ecrans/verifier_lien.dart';
import '../ui/ecrans/verifier_numero.dart';

final _cleRacine = GlobalKey<NavigatorState>();

/// Table de navigation.
///
/// Les quatre onglets vivent dans une coque à état ; tout le reste s'empile
/// par-dessus, sur le navigateur racine, pour couvrir la barre d'onglets.
final GoRouter routeur = GoRouter(
  navigatorKey: _cleRacine,
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, etat) => const EcranDemarrage(),
    ),

    StatefulShellRoute.indexedStack(
      builder: (context, etat, coquille) => Coque(coquille: coquille),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/accueil',
              builder: (context, etat) => const EcranAccueil(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/historique',
              builder: (context, etat) => const EcranHistorique(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/alertes',
              builder: (context, etat) => const EcranAlertes(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profil',
              builder: (context, etat) => const EcranProfil(),
              routes: [
                GoRoute(
                  path: 'signalements',
                  parentNavigatorKey: _cleRacine,
                  builder: (context, etat) => const EcranMesSignalements(),
                ),
              ],
            ),
          ],
        ),
      ],
    ),

    // --- Écrans plein écran ---------------------------------------------
    GoRoute(
      path: '/verifier-numero',
      parentNavigatorKey: _cleRacine,
      builder: (context, etat) =>
          EcranVerifierNumero(valeurInitiale: etat.extra as String?),
    ),
    GoRoute(
      path: '/analyser-message',
      parentNavigatorKey: _cleRacine,
      builder: (context, etat) =>
          EcranAnalyserMessage(contenuInitial: etat.extra as String?),
    ),
    GoRoute(
      path: '/verifier-lien',
      parentNavigatorKey: _cleRacine,
      builder: (context, etat) =>
          EcranVerifierLien(valeurInitiale: etat.extra as String?),
    ),
    GoRoute(
      path: '/resultat',
      parentNavigatorKey: _cleRacine,
      builder: (context, etat) => EcranResultat(verdict: etat.extra as Verdict),
    ),
    GoRoute(
      path: '/signaler',
      parentNavigatorKey: _cleRacine,
      builder: (context, etat) {
        // On accepte soit un verdict complet (depuis un résultat), soit une
        // simple chaîne (depuis un raccourci).
        final extra = etat.extra;
        return EcranSignaler(
          verdict: extra is Verdict ? extra : null,
          cibleInitiale: extra is String ? extra : null,
        );
      },
    ),
    GoRoute(
      path: '/conseils',
      parentNavigatorKey: _cleRacine,
      builder: (context, etat) => const EcranConseils(),
    ),
    GoRoute(
      path: '/mode-vigie',
      parentNavigatorKey: _cleRacine,
      builder: (context, etat) => const EcranModeVigie(),
    ),
    GoRoute(
      path: '/appel-entrant',
      parentNavigatorKey: _cleRacine,
      builder: (context, etat) =>
          EcranAppelEntrant(numero: etat.extra as String?),
    ),
  ],
  errorBuilder: (context, etat) => Scaffold(
    appBar: AppBar(),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.explore_off_rounded, size: 44),
            const SizedBox(height: 16),
            Text('Page introuvable', style: Typo.sousTitre),
            const SizedBox(height: 8),
            Text('${etat.uri}', style: Typo.micro),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => context.go('/accueil'),
              child: const Text('Retour à l\'accueil'),
            ),
          ],
        ),
      ),
    ),
  ),
);