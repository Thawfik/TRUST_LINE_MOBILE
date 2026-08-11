import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../donnees/modeles/historique.dart';
import '../../donnees/modeles/profil.dart';
import '../../donnees/modeles/veille.dart';
import '../../theme/palette.dart';
import '../../theme/theme.dart';
import '../../theme/typographie.dart';
import '../../etat/fournisseurs.dart';
import '../composants/badges.dart';
import '../composants/carte.dart';
import '../composants/etats.dart';
import '../composants/formatage.dart';
import '../composants/marque.dart';

/// Écran d'accueil — tout vient de `GET /api/accueil/`, en un seul aller-retour.
class EcranAccueil extends ConsumerWidget {
  const EcranAccueil({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accueil = ref.watch(accueilProvider);

    return Scaffold(
      body: RefreshIndicator(
        color: Palette.accentSombre,
        onRefresh: () async {
          ref.invalidate(accueilProvider);
          await ref.read(accueilProvider.future);
        },
        child: accueil.when(
          loading: () => const _AccueilChargement(),
          error: (e, _) => ListView(
            children: [
              const SizedBox(height: 120),
              EtatErreur(
                erreur: e,
                onReessayer: () => ref.invalidate(accueilProvider),
              ),
            ],
          ),
          data: (donnees) => _AccueilCharge(donnees: donnees),
        ),
      ),
    );
  }
}

class _AccueilCharge extends StatelessWidget {
  final DonneesAccueil donnees;

  const _AccueilCharge({required this.donnees});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: _Enseigne(stats: donnees.statistiques)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 34),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const TitreSection(
                sourcil: 'Vérifier',
                titre: 'Que voulez-vous contrôler ?',
              ),
              const SizedBox(height: 14),
              const _GrilleActions(),
              const SizedBox(height: 28),
              const TitreSection(
                sourcil: 'Protection active',
                titre: 'Pendant un appel',
              ),
              const SizedBox(height: 14),
              const _CarteVigie(),
              const SizedBox(height: 12),
              const _CarteAppel(),
              if (donnees.verificationsRecentes.isNotEmpty) ...[
                const SizedBox(height: 28),
                _TitreAvecLien(
                  sourcil: 'Historique',
                  titre: 'Vos dernières vérifications',
                  destination: '/historique',
                ),
                const SizedBox(height: 14),
                ...donnees.verificationsRecentes.map(
                  (v) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _LigneRecente(verification: v),
                  ),
                ),
              ],
              if (donnees.alertes.isNotEmpty) ...[
                const SizedBox(height: 28),
                _TitreAvecLien(
                  sourcil: 'Veille',
                  titre: 'Campagnes en cours',
                  destination: '/alertes',
                ),
                const SizedBox(height: 14),
                ...donnees.alertes.take(2).map(
                      (a) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _CarteAlerteResumee(alerte: a),
                      ),
                    ),
              ],
              if (donnees.conseilDuJour != null) ...[
                const SizedBox(height: 28),
                const TitreSection(
                  sourcil: 'Prévention',
                  titre: 'Le réflexe du jour',
                ),
                const SizedBox(height: 14),
                _CarteConseilDuJour(conseil: donnees.conseilDuJour!),
              ],
              const SizedBox(height: 24),
              _BlocCommunaute(communaute: donnees.communaute),
            ]),
          ),
        ),
      ],
    );
  }
}

/// En-tête sombre : identité de l'app et compteurs personnels.
class _Enseigne extends StatelessWidget {
  final StatistiquesAppareil stats;

  const _Enseigne({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: Palette.degradeEncre,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: Palette.ombreEncre,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Lueur d'accent en haut à droite : elle éclaire le dégradé et
          // rappelle le vert du logo sans occuper de place.
          Positioned(
            top: -110,
            right: -70,
            child: HaloMarque(
              taille: 260,
              intensite: 0.22,
              enfant: const SizedBox.shrink(),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              22,
              MediaQuery.of(context).padding.top + 18,
              22,
              22,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Ecusson(taille: 30, clair: true),
                    const SizedBox(width: 11),
                    const MotMarque(taille: 15),
                    const Spacer(),
                    IconButton(
                      onPressed: () => context.push('/conseils'),
                      icon: const Icon(
                        Icons.menu_book_outlined,
                        color: Palette.texteSurEncreDoux,
                        size: 22,
                      ),
                      tooltip: 'Conseils de sécurité',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Vous êtes protégé',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Chaque vérification enrichit la base commune.',
                  style: TextStyle(
                    color: Palette.texteSurEncreDoux,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                // Les compteurs sont posés sur une plaque plus claire : ils se
                // lisent comme un bloc, pas comme trois chiffres flottants.
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Palette.encreProfonde.withValues(alpha: 0.42),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Palette.encreBrume.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      _Compteur(
                        valeur: stats.verifications,
                        libelle: 'Vérifications',
                      ),
                      const _Separateur(),
                      _Compteur(
                        valeur: stats.menacesDetectees,
                        libelle: 'Menaces',
                        couleur: Palette.danger,
                      ),
                      const _Separateur(),
                      _Compteur(
                        valeur: stats.signalements,
                        libelle: 'Signalements',
                      ),
                    ],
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

class _Compteur extends StatelessWidget {
  final int valeur;
  final String libelle;
  final Color couleur;

  const _Compteur({
    required this.valeur,
    required this.libelle,
    this.couleur = Palette.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$valeur',
            style: TextStyle(
              color: couleur,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            libelle,
            style: const TextStyle(
              color: Palette.texteSurEncreDoux,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _Separateur extends StatelessWidget {
  const _Separateur();

  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 30,
        color: Palette.encreBrume.withValues(alpha: 0.45),
        margin: const EdgeInsets.symmetric(horizontal: 14),
      );
}

/// Les quatre actions de vérification, deux par ligne.
///
/// Volontairement pas une `GridView` à ratio fixe : la hauteur d'une tuile
/// dépend du texte, donc de la largeur de l'écran et du réglage de taille de
/// police. Chaque ligne se dimensionne ici sur la plus haute de ses deux
/// tuiles, et rien ne déborde.
class _GrilleActions extends StatelessWidget {
  const _GrilleActions();

  static const _actions = [
    (
      Icons.phone_in_talk_rounded,
      'Un numéro',
      'Réputation communautaire',
      Palette.encre,
      '/verifier-numero',
    ),
    (
      Icons.sms_rounded,
      'Un message',
      'SMS ou messagerie',
      Palette.suspect,
      '/analyser-message',
    ),
    (
      Icons.link_rounded,
      'Un lien',
      'Site frauduleux',
      Palette.danger,
      '/verifier-lien',
    ),
    (
      Icons.flag_rounded,
      'Signaler',
      'Protéger les autres',
      Palette.sur,
      '/signaler',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _LigneActions(_actions.sublist(0, 2)),
        const SizedBox(height: 12),
        _LigneActions(_actions.sublist(2)),
      ],
    );
  }
}

class _LigneActions extends StatelessWidget {
  final List<(IconData, String, String, Color, String)> actions;

  const _LigneActions(this.actions);

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(
              child: _TuileAction(
                icone: actions[i].$1,
                titre: actions[i].$2,
                sousTitre: actions[i].$3,
                couleur: actions[i].$4,
                destination: actions[i].$5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TuileAction extends StatelessWidget {
  final IconData icone;
  final String titre;
  final String sousTitre;
  final Color couleur;
  final String destination;

  const _TuileAction({
    required this.icone,
    required this.titre,
    required this.sousTitre,
    required this.couleur,
    required this.destination,
  });

  @override
  Widget build(BuildContext context) {
    return Carte(
      onTap: () => context.push(destination),
      rembourrage: const EdgeInsets.all(16),
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: couleur.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icone, size: 21, color: couleur),
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titre, style: Typo.carteTitre),
              const SizedBox(height: 3),
              Text(
                sousTitre,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Typo.micro,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CarteVigie extends StatelessWidget {
  const _CarteVigie();

  @override
  Widget build(BuildContext context) => _CarteRaccourci(
        icone: Icons.hearing_rounded,
        couleur: Palette.sur,
        titre: 'Mode Vigie',
        sousTitre: 'Analyse locale d\'un appel — aucun son ne quitte le téléphone',
        destination: '/mode-vigie',
      );
}

class _CarteAppel extends StatelessWidget {
  const _CarteAppel();

  @override
  Widget build(BuildContext context) => _CarteRaccourci(
        icone: Icons.ring_volume_rounded,
        couleur: Palette.danger,
        titre: 'Vérifier un appel entrant',
        sousTitre: 'Le numéro qui vous appelle est-il signalé ?',
        destination: '/appel-entrant',
      );
}

class _CarteRaccourci extends StatelessWidget {
  final IconData icone;
  final Color couleur;
  final String titre;
  final String sousTitre;
  final String destination;

  const _CarteRaccourci({
    required this.icone,
    required this.couleur,
    required this.titre,
    required this.sousTitre,
    required this.destination,
  });

  @override
  Widget build(BuildContext context) {
    return Carte(
      onTap: () => context.push(destination),
      rembourrage: const EdgeInsets.all(16),
      enfant: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: couleur.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icone, color: couleur, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titre, style: Typo.carteTitre),
                const SizedBox(height: 3),
                Text(sousTitre, style: Typo.micro),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Palette.texteFaible),
        ],
      ),
    );
  }
}

class _TitreAvecLien extends StatelessWidget {
  final String sourcil;
  final String titre;
  final String destination;

  const _TitreAvecLien({
    required this.sourcil,
    required this.titre,
    required this.destination,
  });

  @override
  Widget build(BuildContext context) => TitreSection(
        sourcil: sourcil,
        titre: titre,
        actionTexte: 'Tout voir',
        onAction: () => context.go(destination),
      );
}

class _LigneRecente extends StatelessWidget {
  final Verification verification;

  const _LigneRecente({required this.verification});

  @override
  Widget build(BuildContext context) {
    return Carte(
      rembourrage: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      rail: verification.niveau.couleur,
      onTap: () => context.push('/historique'),
      enfant: Row(
        children: [
          Icon(
            Format.iconeVerification(verification.type),
            size: 18,
            color: Palette.texteFaible,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  verification.resume,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Typo.corpsFort.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  '${verification.type.libelle} · ${Format.relative(verification.date)}',
                  style: Typo.micro,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          BadgeVerdict(niveau: verification.niveau, compact: true),
        ],
      ),
    );
  }
}

class _CarteAlerteResumee extends StatelessWidget {
  final Alerte alerte;

  const _CarteAlerteResumee({required this.alerte});

  @override
  Widget build(BuildContext context) {
    return Carte(
      onTap: () => context.go('/alertes'),
      rail: alerte.niveau.couleur,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BadgeVerdict(niveau: alerte.niveau, compact: true),
              const Spacer(),
              Text(Format.relative(alerte.dateDebut), style: Typo.micro),
            ],
          ),
          const SizedBox(height: 12),
          Text(alerte.titre, style: Typo.carteTitre),
          const SizedBox(height: 6),
          Text(
            alerte.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Typo.petit,
          ),
        ],
      ),
    );
  }
}

class _CarteConseilDuJour extends StatelessWidget {
  final Conseil conseil;

  const _CarteConseilDuJour({required this.conseil});

  @override
  Widget build(BuildContext context) {
    return Carte(
      onTap: () => context.push('/conseils'),
      degrade: Palette.degradeEncre,
      couleurBordure: Palette.encreClaire,
      ombres: Palette.ombreRelief,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Format.iconeConseil(conseil.icone),
                color: Palette.accent,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  conseil.titre,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            conseil.resume,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontSize: 13.5,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'Voir les cinq réflexes',
                style: TextStyle(
                  color: Palette.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: Palette.accent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BlocCommunaute extends StatelessWidget {
  final StatistiquesCommunaute communaute;

  const _BlocCommunaute({required this.communaute});

  @override
  Widget build(BuildContext context) {
    return Carte(
      fond: Palette.surfaceCreuse,
      couleurBordure: Palette.bordure,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_rounded,
                  size: 19, color: Palette.texteDoux),
              const SizedBox(width: 9),
              Text('La communauté Trustline', style: Typo.carteTitre),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _MiniStat(
                valeur: communaute.signalements,
                libelle: 'signalements',
              ),
              _MiniStat(
                valeur: communaute.numerosSuivis,
                libelle: 'numéros suivis',
              ),
              _MiniStat(
                valeur: communaute.analyses,
                libelle: 'analyses',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final int valeur;
  final String libelle;

  const _MiniStat({required this.valeur, required this.libelle});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$valeur',
            style: Typo.chiffre.copyWith(fontSize: 20),
          ),
          const SizedBox(height: 2),
          Text(libelle, style: Typo.micro),
        ],
      ),
    );
  }
}

class _AccueilChargement extends StatelessWidget {
  const _AccueilChargement();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Container(
          height: 250,
          decoration: const BoxDecoration(
            gradient: Palette.degradeEncre,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(30),
              bottomRight: Radius.circular(30),
            ),
            boxShadow: Palette.ombreEncre,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Squelette(hauteur: 14, largeur: 120),
              const SizedBox(height: 16),
              for (var ligne = 0; ligne < 2; ligne++) ...[
                if (ligne > 0) const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Squelette(hauteur: 148, rayon: ThemeTrust.rayon),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Squelette(hauteur: 148, rayon: ThemeTrust.rayon),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              Squelette(hauteur: 76, rayon: ThemeTrust.rayon),
              const SizedBox(height: 12),
              Squelette(hauteur: 76, rayon: ThemeTrust.rayon),
            ],
          ),
        ),
      ],
    );
  }
}