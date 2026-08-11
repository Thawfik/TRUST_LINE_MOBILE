import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/erreurs.dart';
import '../../etat/fournisseurs.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';
import '../composants/marque.dart';

/// Écran de démarrage.
///
/// Il fait un vrai travail : déclarer l'appareil au backend. Tant que cet appel
/// n'a pas abouti, l'application n'a pas d'identité et l'historique ne peut pas
/// fonctionner — on affiche donc l'échec ici plutôt que de laisser chaque écran
/// se planter séparément.
///
/// Le verrou est centré sur l'écran entier, à la même largeur que sur les
/// écrans de lancement natifs : quand Flutter prend la main, le logo ne bouge
/// pas d'un pixel. Seule la zone d'état, en bas, apparaît en fondu.
class EcranDemarrage extends ConsumerStatefulWidget {
  const EcranDemarrage({super.key});

  @override
  ConsumerState<EcranDemarrage> createState() => _EcranDemarrageState();
}

class _EcranDemarrageState extends ConsumerState<EcranDemarrage> {
  Object? _erreur;
  bool _enCours = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _demarrer());
  }

  Future<void> _demarrer() async {
    setState(() {
      _enCours = true;
      _erreur = null;
    });

    final debut = DateTime.now();
    try {
      ref.invalidate(enregistrementProvider);
      await ref.read(enregistrementProvider.future);

      // On laisse le logo respirer un instant, sans jamais rallonger un
      // démarrage déjà lent.
      final ecoule = DateTime.now().difference(debut);
      const minimum = Duration(milliseconds: 900);
      if (ecoule < minimum) await Future.delayed(minimum - ecoule);

      if (mounted) context.go('/accueil');
    } catch (e) {
      if (mounted) {
        setState(() {
          _erreur = e;
          _enCours = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.encre,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: Palette.degradeEncre),
        child: Stack(
          children: [
            // Lueur verte derrière le bouclier : la marque est éclairée, pas
            // posée sur un aplat.
            Center(
              child: HaloMarque(
                taille: largeurVerrouLancement * 1.9,
                intensite: 0.16,
                enfant: const VerrouMarque(
                  largeur: largeurVerrouLancement,
                  clair: true,
                ),
              ),
            ),
            Positioned(
              left: 32,
              right: 32,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 34),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    child: _enCours
                        ? const _Attente()
                        : _erreur != null
                            ? _EchecDemarrage(
                                erreur: _erreur!,
                                onReessayer: _demarrer,
                              )
                            : const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Attente extends StatelessWidget {
  const _Attente();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            valueColor: AlwaysStoppedAnimation(Palette.accent),
            backgroundColor: Palette.encreVoilee,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Connexion au service Trustline…',
          style: Typo.micro.copyWith(color: Palette.texteSurEncreFaible),
        ),
      ],
    );
  }
}

class _EchecDemarrage extends StatelessWidget {
  final Object erreur;
  final VoidCallback onReessayer;

  const _EchecDemarrage({required this.erreur, required this.onReessayer});

  @override
  Widget build(BuildContext context) {
    final message = erreur is ErreurApi
        ? (erreur as ErreurApi).message
        : 'Le service est injoignable pour le moment.';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Palette.encreClaire.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Palette.encreBrume.withValues(alpha: 0.5)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.wifi_off_rounded,
                  color: Palette.suspect, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Palette.texteSurEncre,
                    fontSize: 13.5,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ElevatedButton.icon(
          onPressed: onReessayer,
          icon: const Icon(Icons.refresh_rounded, size: 19),
          label: const Text('Réessayer'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Palette.accent,
            foregroundColor: Palette.encre,
          ),
        ),
      ],
    );
  }
}