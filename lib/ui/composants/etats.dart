import 'package:flutter/material.dart';

import '../../core/erreurs.dart';
import '../../theme/palette.dart';
import '../../theme/theme.dart';
import '../../theme/typographie.dart';

/// Écran vide : ce n'est pas une erreur, il n'y a simplement rien à montrer.
class EtatVide extends StatelessWidget {
  final IconData icone;
  final String titre;
  final String message;
  final String? actionTexte;
  final VoidCallback? onAction;

  const EtatVide({
    super.key,
    required this.icone,
    required this.titre,
    required this.message,
    this.actionTexte,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: const BoxDecoration(
                color: Palette.surfaceCreuse,
                shape: BoxShape.circle,
              ),
              child: Icon(icone, size: 32, color: Palette.texteFaible),
            ),
            const SizedBox(height: 20),
            Text(titre, style: Typo.sousTitre, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message, style: Typo.petit, textAlign: TextAlign.center),
            if (actionTexte != null) ...[
              const SizedBox(height: 22),
              OutlinedButton(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(180, 46),
                ),
                child: Text(actionTexte!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Écran d'erreur : le message vient de [ErreurApi], donc déjà en français et
/// actionnable. Le bouton n'apparaît que si réessayer a un sens.
class EtatErreur extends StatelessWidget {
  final Object erreur;
  final VoidCallback? onReessayer;

  const EtatErreur({super.key, required this.erreur, this.onReessayer});

  @override
  Widget build(BuildContext context) {
    final api = erreur is ErreurApi ? erreur as ErreurApi : null;
    final horsLigne = api?.type == TypeErreur.reseau;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: const BoxDecoration(
                color: Palette.dangerVoile,
                shape: BoxShape.circle,
              ),
              child: Icon(
                horsLigne ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
                size: 32,
                color: Palette.danger,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              horsLigne ? 'Pas de connexion' : 'Une erreur est survenue',
              style: Typo.sousTitre,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              api?.message ?? '$erreur',
              style: Typo.petit,
              textAlign: TextAlign.center,
            ),
            if (onReessayer != null && (api == null || api.estRecuperable)) ...[
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed: onReessayer,
                icon: const Icon(Icons.refresh_rounded, size: 19),
                label: const Text('Réessayer'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(200, 48),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Rectangle gris animé, brique des écrans de chargement.
class Squelette extends StatefulWidget {
  final double hauteur;
  final double? largeur;
  final double rayon;

  const Squelette({
    super.key,
    required this.hauteur,
    this.largeur,
    this.rayon = 8,
  });

  @override
  State<Squelette> createState() => _SqueletteState();
}

class _SqueletteState extends State<Squelette>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controleur = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controleur,
      builder: (context, _) => Container(
        height: widget.hauteur,
        width: widget.largeur,
        decoration: BoxDecoration(
          color: Color.lerp(
            Palette.surfaceCreuse,
            Palette.bordure,
            _controleur.value,
          ),
          borderRadius: BorderRadius.circular(widget.rayon),
        ),
      ),
    );
  }
}

/// Liste de cartes fantômes, affichée pendant le premier chargement.
class SqueletteListe extends StatelessWidget {
  final int nombre;

  const SqueletteListe({super.key, this.nombre = 4});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: nombre,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Palette.surface,
          borderRadius: BorderRadius.circular(ThemeTrust.rayon),
          border: Border.all(color: Palette.bordure),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Squelette(hauteur: 12, largeur: 90),
            SizedBox(height: 12),
            Squelette(hauteur: 16),
            SizedBox(height: 8),
            Squelette(hauteur: 16, largeur: 190),
          ],
        ),
      ),
    );
  }
}