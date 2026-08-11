import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../donnees/modeles/veille.dart';
import '../../etat/fournisseurs.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';
import '../composants/badges.dart';
import '../composants/carte.dart';
import '../composants/etats.dart';
import '../composants/formatage.dart';

/// Campagnes d'arnaque en cours, publiées par l'équipe de veille Trustline.
class EcranAlertes extends ConsumerWidget {
  const EcranAlertes({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertes = ref.watch(alertesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Alertes en cours')),
      body: RefreshIndicator(
        color: Palette.accentSombre,
        onRefresh: () async {
          ref.invalidate(alertesProvider);
          await ref.read(alertesProvider.future);
        },
        child: alertes.when(
          loading: () => const SqueletteListe(nombre: 3),
          error: (e, _) => ListView(
            children: [
              const SizedBox(height: 90),
              EtatErreur(
                erreur: e,
                onReessayer: () => ref.invalidate(alertesProvider),
              ),
            ],
          ),
          data: (liste) => liste.isEmpty
              ? ListView(
                  children: const [
                    SizedBox(height: 90),
                    EtatVide(
                      icone: Icons.campaign_outlined,
                      titre: 'Aucune campagne active',
                      message: 'Aucune vague d\'arnaque n\'est signalée en ce '
                          'moment. Restez néanmoins vigilant.',
                    ),
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                  itemCount: liste.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, i) =>
                      i == 0 ? const _Entete() : _CarteAlerte(alerte: liste[i - 1]),
                ),
        ),
      ),
    );
  }
}

class _Entete extends StatelessWidget {
  const _Entete();

  @override
  Widget build(BuildContext context) {
    return Carte(
      fond: Palette.encre,
      couleurBordure: Palette.encre,
      enfant: Row(
        children: [
          const Icon(Icons.podcasts_rounded, color: Palette.accent, size: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Veille communautaire',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Les campagnes ci-dessous circulent en ce moment au Togo. '
                  'Elles sont confirmées par les signalements reçus.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.62),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CarteAlerte extends StatelessWidget {
  final Alerte alerte;

  const _CarteAlerte({required this.alerte});

  @override
  Widget build(BuildContext context) {
    return Carte(
      rail: alerte.niveau.couleur,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BadgeVerdict(niveau: alerte.niveau, compact: true),
              if (alerte.epinglee) ...[
                const SizedBox(width: 8),
                const Etiquette(
                  texte: 'À LA UNE',
                  icone: Icons.push_pin_rounded,
                  couleur: Palette.accentSombre,
                ),
              ],
              const Spacer(),
              Text(Format.relative(alerte.dateDebut), style: Typo.micro),
            ],
          ),
          const SizedBox(height: 14),
          Text(alerte.titre, style: Typo.sousTitre),
          const SizedBox(height: 8),
          Text(alerte.description, style: Typo.corps),
          if (alerte.recommandation.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Palette.surfaceCreuse,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb_outline_rounded,
                      size: 17, color: Palette.accentSombre),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      alerte.recommandation,
                      style: Typo.petit.copyWith(color: Palette.texte),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.flag_rounded,
                  size: 14, color: Palette.texteFaible),
              const SizedBox(width: 6),
              Text('${alerte.nombreSignalements} signalements',
                  style: Typo.micro),
              const SizedBox(width: 16),
              const Icon(Icons.route_rounded,
                  size: 14, color: Palette.texteFaible),
              const SizedBox(width: 6),
              Expanded(child: Text(alerte.canalLibelle, style: Typo.micro)),
              TextButton(
                onPressed: () => context.push('/signaler'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('J\'y ai été confronté'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}