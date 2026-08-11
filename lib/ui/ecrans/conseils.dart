import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../donnees/modeles/veille.dart';
import '../../etat/fournisseurs.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';
import '../composants/carte.dart';
import '../composants/etats.dart';
import '../composants/formatage.dart';

/// Fiches de prévention servies par le backend.
class EcranConseils extends ConsumerWidget {
  const EcranConseils({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conseils = ref.watch(conseilsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Conseils de sécurité')),
      body: RefreshIndicator(
        color: Palette.accentSombre,
        onRefresh: () async {
          ref.invalidate(conseilsProvider);
          await ref.read(conseilsProvider.future);
        },
        child: conseils.when(
          loading: () => const SqueletteListe(nombre: 3),
          error: (e, _) => ListView(
            children: [
              const SizedBox(height: 90),
              EtatErreur(
                erreur: e,
                onReessayer: () => ref.invalidate(conseilsProvider),
              ),
            ],
          ),
          data: (liste) => liste.isEmpty
              ? ListView(
                  children: const [
                    SizedBox(height: 90),
                    EtatVide(
                      icone: Icons.menu_book_outlined,
                      titre: 'Aucun conseil publié',
                      message: 'Les fiches de prévention arriveront bientôt.',
                    ),
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                  itemCount: liste.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, i) => i == 0
                      ? const _Entete()
                      : _CarteConseil(
                          conseil: liste[i - 1],
                          numero: i,
                        ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Reconnaître une arnaque', style: Typo.affiche),
        const SizedBox(height: 10),
        Text(
          'Quelques réflexes suffisent à éviter la grande majorité des fraudes '
          'rencontrées au Togo.',
          style: Typo.corps,
        ),
      ],
    );
  }
}

class _CarteConseil extends StatelessWidget {
  final Conseil conseil;
  final int numero;

  const _CarteConseil({required this.conseil, required this.numero});

  @override
  Widget build(BuildContext context) {
    return Carte(
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Palette.accentVoile,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Format.iconeConseil(conseil.icone),
                  size: 20,
                  color: Palette.accentSombre,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('RÉFLEXE $numero', style: Typo.sourcil),
                    const SizedBox(height: 4),
                    Text(conseil.titre, style: Typo.sousTitre),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(conseil.resume, style: Typo.corps),
          if (conseil.points.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 14),
            for (final point in conseil.points)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Icon(Icons.circle, size: 5, color: Palette.sur),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        point,
                        style: Typo.petit.copyWith(color: Palette.texte),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}