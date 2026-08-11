import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../donnees/modeles/signalement.dart';
import '../../etat/fournisseurs.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';
import '../composants/carte.dart';
import '../composants/etats.dart';
import '../composants/formatage.dart';

/// Suivi des signalements envoyés depuis cet appareil, avec leur modération.
class EcranMesSignalements extends ConsumerWidget {
  const EcranMesSignalements({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signalements = ref.watch(mesSignalementsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mes signalements')),
      body: RefreshIndicator(
        color: Palette.accentSombre,
        onRefresh: () async {
          ref.invalidate(mesSignalementsProvider);
          await ref.read(mesSignalementsProvider.future);
        },
        child: signalements.when(
          loading: () => const SqueletteListe(),
          error: (e, _) => ListView(
            children: [
              const SizedBox(height: 100),
              EtatErreur(
                erreur: e,
                onReessayer: () => ref.invalidate(mesSignalementsProvider),
              ),
            ],
          ),
          data: (page) {
            if (page.elements.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 90),
                  EtatVide(
                    icone: Icons.flag_outlined,
                    titre: 'Aucun signalement',
                    message: 'Quand vous signalez un numéro, un lien ou un '
                        'message, il apparaît ici avec son statut de modération.',
                    actionTexte: 'Signaler une arnaque',
                    onAction: () => context.push('/signaler'),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: page.elements.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                if (i == 0) return _Entete(total: page.total);
                return _CarteSignalement(signalement: page.elements[i - 1]);
              },
            );
          },
        ),
      ),
    );
  }
}

class _Entete extends StatelessWidget {
  final int total;

  const _Entete({required this.total});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        '$total signalement${total > 1 ? 's' : ''} envoyé'
        '${total > 1 ? 's' : ''} depuis cet appareil. La modération les vérifie '
        'avant qu\'ils ne pèsent pleinement sur la réputation d\'une cible.',
        style: Typo.petit,
      ),
    );
  }
}

class _CarteSignalement extends StatelessWidget {
  final Signalement signalement;

  const _CarteSignalement({required this.signalement});

  (Color, IconData) get _apparenceStatut => switch (signalement.statut) {
        StatutSignalement.valide => (Palette.sur, Icons.verified_rounded),
        StatutSignalement.enAttente => (
            Palette.texteDoux,
            Icons.hourglass_bottom_rounded
          ),
        StatutSignalement.conteste => (
            Palette.suspect,
            Icons.help_outline_rounded
          ),
        StatutSignalement.rejete => (Palette.danger, Icons.block_rounded),
      };

  @override
  Widget build(BuildContext context) {
    final (couleur, icone) = _apparenceStatut;

    return Carte(
      rail: couleur,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icone, size: 15, color: couleur),
              const SizedBox(width: 7),
              Text(
                signalement.statut.libelle,
                style: Typo.micro.copyWith(
                  color: couleur,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(Format.relative(signalement.date), style: Typo.micro),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            signalement.cible,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Typo.carteTitre,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Puce(texte: signalement.type.libelle),
              _Puce(texte: signalement.categorie.libelle),
              if (signalement.montantPerdu != null)
                _Puce(
                  texte: Format.montantFcfa(signalement.montantPerdu!),
                  couleur: Palette.danger,
                ),
            ],
          ),
          if (signalement.commentaire.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              signalement.commentaire,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Typo.petit,
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.confirmation_number_outlined,
                  size: 14, color: Palette.texteFaible),
              const SizedBox(width: 7),
              Text(signalement.reference, style: Typo.micro),
            ],
          ),
        ],
      ),
    );
  }
}

class _Puce extends StatelessWidget {
  final String texte;
  final Color? couleur;

  const _Puce({required this.texte, this.couleur});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Palette.surfaceCreuse,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        texte,
        style: Typo.micro.copyWith(
          color: couleur ?? Palette.texteDoux,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}