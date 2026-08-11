import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../donnees/modeles/historique.dart';
import '../../donnees/modeles/verdict.dart';
import '../../etat/fournisseurs.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';
import '../composants/badges.dart';
import '../composants/carte.dart';
import '../composants/etats.dart';
import '../composants/formatage.dart';
import '../composants/lancement_analyse.dart';

/// Historique des vérifications, servi par le backend et filtrable par type.
class EcranHistorique extends ConsumerStatefulWidget {
  const EcranHistorique({super.key});

  @override
  ConsumerState<EcranHistorique> createState() => _EcranHistoriqueState();
}

class _EcranHistoriqueState extends ConsumerState<EcranHistorique> {
  final _defilement = ScrollController();

  @override
  void initState() {
    super.initState();
    _defilement.addListener(_surDefilement);
  }

  @override
  void dispose() {
    _defilement.removeListener(_surDefilement);
    _defilement.dispose();
    super.dispose();
  }

  /// Charge la page suivante quand on approche du bas de la liste.
  void _surDefilement() {
    if (!_defilement.hasClients) return;
    final reste = _defilement.position.maxScrollExtent - _defilement.offset;
    if (reste < 400) {
      ref.read(historiqueProvider.notifier).chargerSuite();
    }
  }

  Future<void> _confirmerVidage() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: const Text('Vider l\'historique ?'),
        content: const Text(
          'Toutes vos vérifications seront définitivement supprimées du '
          'serveur. Les signalements que vous avez envoyés, eux, sont '
          'conservés : ils protègent la communauté.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogue).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogue).pop(true),
            style: TextButton.styleFrom(foregroundColor: Palette.danger),
            child: const Text('Tout supprimer'),
          ),
        ],
      ),
    );
    if (confirme != true) return;

    try {
      final supprimes = await ref.read(historiqueProvider.notifier).vider();
      if (mounted) {
        afficherInfo(context, '$supprimes entrée(s) supprimée(s).');
      }
    } catch (e) {
      if (mounted) afficherErreur(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final historique = ref.watch(historiqueProvider);
    final filtre = ref.watch(filtreHistoriqueProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique'),
        actions: [
          if ((historique.valueOrNull?.elements.isNotEmpty ?? false))
            IconButton(
              tooltip: 'Vider l\'historique',
              onPressed: _confirmerVidage,
              icon: const Icon(Icons.delete_sweep_outlined, size: 22),
            ),
        ],
      ),
      body: Column(
        children: [
          _BarreFiltres(actif: filtre),
          Expanded(
            child: RefreshIndicator(
              color: Palette.accentSombre,
              onRefresh: () =>
                  ref.read(historiqueProvider.notifier).rafraichir(),
              child: historique.when(
                loading: () => const SqueletteListe(),
                error: (e, _) => ListView(
                  children: [
                    const SizedBox(height: 80),
                    EtatErreur(
                      erreur: e,
                      onReessayer: () => ref.invalidate(historiqueProvider),
                    ),
                  ],
                ),
                data: (etat) => etat.elements.isEmpty
                    ? ListView(
                        children: [
                          const SizedBox(height: 70),
                          EtatVide(
                            icone: Icons.history_rounded,
                            titre: filtre == null
                                ? 'Aucune vérification'
                                : 'Rien dans ce filtre',
                            message: filtre == null
                                ? 'Vos analyses de numéros, messages et liens '
                                    'apparaîtront ici.'
                                : 'Aucune vérification de ce type pour '
                                    'l\'instant.',
                            actionTexte: filtre == null ? null : 'Tout afficher',
                            onAction: () => ref
                                .read(filtreHistoriqueProvider.notifier)
                                .state = null,
                          ),
                        ],
                      )
                    : ListView.separated(
                        controller: _defilement,
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                        itemCount: etat.elements.length + 1,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          if (i == etat.elements.length) {
                            return _PiedListe(etat: etat);
                          }
                          return _LigneHistorique(
                            verification: etat.elements[i],
                          );
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarreFiltres extends ConsumerWidget {
  final TypeVerification? actif;

  const _BarreFiltres({required this.actif});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void choisir(TypeVerification? type) =>
        ref.read(filtreHistoriqueProvider.notifier).state = type;

    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          _Puce(
            libelle: 'Tout',
            actif: actif == null,
            onTap: () => choisir(null),
          ),
          for (final type in TypeVerification.values)
            _Puce(
              libelle: type.libelle,
              actif: actif == type,
              onTap: () => choisir(type),
            ),
        ],
      ),
    );
  }
}

class _Puce extends StatelessWidget {
  final String libelle;
  final bool actif;
  final VoidCallback onTap;

  const _Puce({
    required this.libelle,
    required this.actif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
      child: Material(
        color: actif ? Palette.encre : Palette.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: actif ? Palette.encre : Palette.bordure,
              ),
            ),
            child: Text(
              libelle,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: actif ? Colors.white : Palette.texteDoux,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LigneHistorique extends ConsumerWidget {
  final Verification verification;

  const _LigneHistorique({required this.verification});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: ValueKey(verification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 22),
        decoration: BoxDecoration(
          color: Palette.dangerVoile,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Palette.danger),
      ),
      onDismissed: (_) async {
        try {
          await ref.read(historiqueProvider.notifier).supprimer(verification);
        } catch (e) {
          if (context.mounted) afficherErreur(context, e);
        }
      },
      child: Carte(
        rail: verification.niveau.couleur,
        rembourrage: const EdgeInsets.all(15),
        onTap: () => _ouvrir(context),
        enfant: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: verification.niveau.couleurVoilee,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Format.iconeVerification(verification.type),
                    size: 17,
                    color: verification.niveau.couleur,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        verification.type.libelle.toUpperCase(),
                        style: Typo.sourcil.copyWith(fontSize: 10),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        verification.resume,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Typo.corpsFort.copyWith(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                BadgeVerdict(niveau: verification.niveau, compact: true),
                const SizedBox(width: 10),
                Text(
                  '${verification.score}/100',
                  style: Typo.micro.copyWith(
                    color: verification.niveau.couleur,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(Format.relative(verification.date), style: Typo.micro),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _ouvrir(BuildContext context) {
    final verdict = verification.verdict;
    if (verdict == null) {
      afficherInfo(
        context,
        'Le détail de cette entrée n\'est pas disponible.',
      );
      return;
    }
    context.push('/resultat', extra: verdict);
  }
}

class _PiedListe extends StatelessWidget {
  final EtatHistorique etat;

  const _PiedListe({required this.etat});

  @override
  Widget build(BuildContext context) {
    if (etat.chargementSuite) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 22),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
        ),
      );
    }
    if (etat.aSuivante) return const SizedBox(height: 20);

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Center(
        child: Text(
          '${etat.total} vérification${etat.total > 1 ? 's' : ''} au total',
          style: Typo.micro,
        ),
      ),
    );
  }
}