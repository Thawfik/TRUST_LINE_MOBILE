import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/analyse.dart';
import '../models/numero.dart';
import '../screens/accueil_screen.dart';
import '../screens/alertes_screen.dart';
import '../screens/analyser_message_screen.dart';
import '../screens/appel_entrant_screen.dart';
import '../screens/conseils_screen.dart';
import '../screens/coque_screen.dart';
import '../screens/historique_screen.dart';
import '../screens/mode_vigie_screen.dart';
import '../screens/profil_screen.dart';
import '../screens/resultat_analyse_screen.dart';
import '../screens/resultat_numero_screen.dart';
import '../screens/signaler_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/verifier_lien_screen.dart';
import '../screens/verifier_numero_screen.dart';

final _cleRacine = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: _cleRacine,
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),

    // ---- Onglets persistants -------------------------------------------
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => CoqueScreen(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/accueil',
            builder: (context, state) => const AccueilScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/historique',
            builder: (context, state) => const HistoriqueScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/alertes',
            builder: (context, state) => const AlertesScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/profil',
            builder: (context, state) => const ProfilScreen(),
          ),
        ]),
      ],
    ),

    // ---- Écrans plein écran --------------------------------------------
    GoRoute(
      path: '/verifier-numero',
      parentNavigatorKey: _cleRacine,
      builder: (context, state) => const VerifierNumeroScreen(),
    ),
    GoRoute(
      path: '/resultat-numero',
      parentNavigatorKey: _cleRacine,
      builder: (context, state) =>
          ResultatNumeroScreen(resultat: state.extra as NumeroResult),
    ),
    GoRoute(
      path: '/analyser-message',
      parentNavigatorKey: _cleRacine,
      builder: (context, state) =>
          AnalyserMessageScreen(contenuInitial: state.extra as String?),
    ),
    GoRoute(
      path: '/verifier-lien',
      parentNavigatorKey: _cleRacine,
      builder: (context, state) => const VerifierLienScreen(),
    ),
    GoRoute(
      path: '/resultat-analyse',
      parentNavigatorKey: _cleRacine,
      builder: (context, state) =>
          ResultatAnalyseScreen(resultat: state.extra as AnalyseResult),
    ),
    GoRoute(
      path: '/signaler',
      parentNavigatorKey: _cleRacine,
      builder: (context, state) =>
          SignalerScreen(cibleInitiale: state.extra as String?),
    ),
    GoRoute(
      path: '/conseils',
      parentNavigatorKey: _cleRacine,
      builder: (context, state) => const ConseilsScreen(),
    ),
    GoRoute(
      path: '/mode-vigie',
      parentNavigatorKey: _cleRacine,
      builder: (context, state) => const ModeVigieScreen(),
    ),
    GoRoute(
      path: '/appel-entrant',
      parentNavigatorKey: _cleRacine,
      builder: (context, state) => const AppelEntrantScreen(),
    ),
  ],
  errorBuilder: (context, state) => Scaffold(
    body: Center(child: Text('Page introuvable : ${state.uri}')),
  ),
);
