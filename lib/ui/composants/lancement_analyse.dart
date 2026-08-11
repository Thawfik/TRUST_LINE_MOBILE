import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/erreurs.dart';
import '../../donnees/modeles/verdict.dart';
import '../../etat/fournisseurs.dart';
import '../../theme/palette.dart';

/// Exécute une analyse et ouvre l'écran de résultat.
///
/// Mutualise ce que les trois écrans de saisie font pareil : basculer l'état de
/// chargement, traduire l'échec en message lisible, rafraîchir les compteurs
/// puisque le backend vient d'ajouter une ligne d'historique.
Future<void> executerAnalyse({
  required BuildContext context,
  required WidgetRef ref,
  required Future<Verdict> Function() analyse,
  required ValueChanged<bool> majChargement,
}) async {
  majChargement(true);
  try {
    final verdict = await analyse();
    if (!context.mounted) return;

    // Le verdict vient d'entrer dans l'historique côté serveur.
    ref.invalidate(accueilProvider);
    ref.invalidate(historiqueProvider);
    ref.invalidate(profilProvider);

    context.push('/resultat', extra: verdict);
  } catch (e) {
    if (context.mounted) afficherErreur(context, e);
  } finally {
    majChargement(false);
  }
}

/// Affiche une erreur d'API en bas d'écran, sans jargon technique.
void afficherErreur(BuildContext context, Object erreur) {
  final message =
      erreur is ErreurApi ? erreur.message : 'Une erreur est survenue.';

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded,
                color: Palette.suspect, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );
}

/// Confirmation courte et neutre (suppression, copie…).
void afficherInfo(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Indicateur de chargement dimensionné pour l'icône d'un bouton plein.
class IndicateurBouton extends StatelessWidget {
  final Color couleur;

  const IndicateurBouton({super.key, this.couleur = Colors.white});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 19,
        height: 19,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          valueColor: AlwaysStoppedAnimation(couleur),
        ),
      );
}