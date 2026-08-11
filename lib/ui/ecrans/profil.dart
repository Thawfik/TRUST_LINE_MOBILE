import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../donnees/modeles/profil.dart';
import '../../etat/fournisseurs.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';
import '../composants/carte.dart';
import '../composants/etats.dart';
import '../composants/formatage.dart';
import '../composants/lancement_analyse.dart';
import '../composants/marque.dart';

/// Profil anonyme : compteurs réels, confidentialité, réglages techniques.
class EcranProfil extends ConsumerWidget {
  const EcranProfil({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(profilProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: RefreshIndicator(
        color: Palette.accentSombre,
        onRefresh: () async {
          ref.invalidate(profilProvider);
          await ref.read(profilProvider.future);
        },
        child: profil.when(
          loading: () => const SqueletteListe(nombre: 3),
          error: (e, _) => ListView(
            children: [
              const SizedBox(height: 90),
              EtatErreur(
                erreur: e,
                onReessayer: () => ref.invalidate(profilProvider),
              ),
            ],
          ),
          data: (donnees) => _ProfilCharge(profil: donnees),
        ),
      ),
    );
  }
}

class _ProfilCharge extends ConsumerWidget {
  final ProfilAppareil profil;

  const _ProfilCharge({required this.profil});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = profil.statistiques;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        _CarteIdentite(profil: profil),
        const SizedBox(height: 22),
        const TitreSection(
          sourcil: 'Votre contribution',
          titre: 'Ce que vous avez fait',
        ),
        const SizedBox(height: 14),
        Carte(
          enfant: Column(
            children: [
              _Statistique(
                icone: Icons.search_rounded,
                libelle: 'Vérifications effectuées',
                valeur: stats.verifications,
              ),
              const Divider(height: 24),
              _Statistique(
                icone: Icons.gpp_bad_rounded,
                libelle: 'Menaces à risque élevé détectées',
                valeur: stats.menacesDetectees,
                couleur: Palette.danger,
              ),
              const Divider(height: 24),
              _Statistique(
                icone: Icons.flag_rounded,
                libelle: 'Signalements envoyés',
                valeur: stats.signalements,
              ),
              const Divider(height: 24),
              _Statistique(
                icone: Icons.verified_rounded,
                libelle: 'Signalements validés par la modération',
                valeur: stats.signalementsValides,
                couleur: Palette.sur,
              ),
              const Divider(height: 24),
              _Statistique(
                icone: Icons.hearing_rounded,
                libelle: 'Sessions Mode Vigie',
                valeur: stats.sessionsVigie,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const TitreSection(sourcil: 'Suivi', titre: 'Vos données'),
        const SizedBox(height: 14),
        _Tuile(
          icone: Icons.flag_outlined,
          titre: 'Mes signalements',
          sousTitre: 'Suivre le statut de modération',
          onTap: () => context.push('/profil/signalements'),
        ),
        _Tuile(
          icone: Icons.menu_book_outlined,
          titre: 'Conseils de sécurité',
          sousTitre: 'Les réflexes qui évitent la plupart des fraudes',
          onTap: () => context.push('/conseils'),
        ),
        _Tuile(
          icone: Icons.delete_sweep_outlined,
          titre: 'Effacer mon historique',
          sousTitre: 'Supprime définitivement vos vérifications du serveur',
          onTap: () => _confirmerEffacement(context, ref),
        ),
        const SizedBox(height: 22),
        const TitreSection(
          sourcil: 'Confidentialité',
          titre: 'Ce que nous ne faisons pas',
        ),
        const SizedBox(height: 14),
        const _ReglageAnalyseVigie(),
        const SizedBox(height: 12),
        const _CarteConfidentialite(),
        const SizedBox(height: 22),
        const TitreSection(sourcil: 'Technique', titre: 'Application'),
        const SizedBox(height: 14),
        Carte(
          enfant: Column(
            children: [
              _LigneInfo(libelle: 'Version', valeur: Config.versionApp),
              const Divider(height: 22),
              _LigneInfo(libelle: 'Plateforme', valeur: profil.plateforme),
              const Divider(height: 22),
              _LigneInfo(
                libelle: 'Membre depuis',
                valeur: Format.dateLongue(profil.membreDepuis),
              ),
              const Divider(height: 22),
              _LigneInfo(
                libelle: 'Point d\'accès',
                valeur: ref.read(clientApiProvider).urlBase,
              ),
              const Divider(height: 22),
              _LigneInfo(
                libelle: 'Identifiant anonyme',
                valeur: profil.deviceId,
                copiable: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _CarteCommunaute(communaute: profil.communaute),
        const SizedBox(height: 30),
        const Center(child: VerrouMarque(largeur: 176)),
        const SizedBox(height: 26),
      ],
    );
  }

  Future<void> _confirmerEffacement(BuildContext context, WidgetRef ref) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: const Text('Effacer votre historique ?'),
        content: const Text(
          'Vos vérifications seront supprimées du serveur, sans retour '
          'possible. Vos signalements restent en base : ils protègent la '
          'communauté et ne vous identifient pas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogue).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogue).pop(true),
            style: TextButton.styleFrom(foregroundColor: Palette.danger),
            child: const Text('Effacer'),
          ),
        ],
      ),
    );
    if (confirme != true || !context.mounted) return;

    try {
      final supprimes = await ref.read(historiqueProvider.notifier).vider();
      if (context.mounted) {
        afficherInfo(context, '$supprimes entrée(s) supprimée(s).');
      }
    } catch (e) {
      if (context.mounted) afficherErreur(context, e);
    }
  }
}

class _CarteIdentite extends StatelessWidget {
  final ProfilAppareil profil;

  const _CarteIdentite({required this.profil});

  @override
  Widget build(BuildContext context) {
    return Carte(
      fond: Palette.encre,
      couleurBordure: Palette.encre,
      rembourrage: const EdgeInsets.all(22),
      enfant: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: Palette.accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(
                color: Palette.accent.withValues(alpha: 0.3),
              ),
            ),
            child: const Icon(Icons.person_rounded,
                color: Palette.accent, size: 30),
          ),
          const SizedBox(height: 14),
          const Text(
            'Utilisateur anonyme',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Aucun compte, aucun numéro, aucune donnée personnelle collectée.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _Statistique extends StatelessWidget {
  final IconData icone;
  final String libelle;
  final int valeur;
  final Color couleur;

  const _Statistique({
    required this.icone,
    required this.libelle,
    required this.valeur,
    this.couleur = Palette.texteDoux,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icone, size: 18, color: couleur),
        const SizedBox(width: 12),
        Expanded(child: Text(libelle, style: Typo.petit)),
        Text('$valeur', style: Typo.corpsFort.copyWith(fontSize: 16)),
      ],
    );
  }
}

class _Tuile extends StatelessWidget {
  final IconData icone;
  final String titre;
  final String sousTitre;
  final VoidCallback onTap;

  const _Tuile({
    required this.icone,
    required this.titre,
    required this.sousTitre,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Carte(
        rembourrage: const EdgeInsets.all(15),
        onTap: onTap,
        enfant: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Palette.surfaceCreuse,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icone, size: 19, color: Palette.encre),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titre, style: Typo.corpsFort.copyWith(fontSize: 14.5)),
                  const SizedBox(height: 2),
                  Text(sousTitre, style: Typo.micro),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Palette.texteFaible),
          ],
        ),
      ),
    );
  }
}

/// Interrupteur de l'analyse approfondie du Mode Vigie.
///
/// Le consentement se donne dans le Mode Vigie ; il doit pouvoir se reprendre
/// ailleurs — un consentement qu'on ne peut plus retirer n'en est pas un.
class _ReglageAnalyseVigie extends ConsumerStatefulWidget {
  const _ReglageAnalyseVigie();

  @override
  ConsumerState<_ReglageAnalyseVigie> createState() =>
      _ReglageAnalyseVigieState();
}

class _ReglageAnalyseVigieState extends ConsumerState<_ReglageAnalyseVigie> {
  @override
  Widget build(BuildContext context) {
    final consentement = ref.read(consentementVigieProvider);
    final actif = consentement.accorde ?? false;

    return Carte(
      rembourrage: const EdgeInsets.fromLTRB(18, 6, 10, 6),
      enfant: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: actif,
        activeThumbColor: Palette.accentSombre,
        title: Text('Analyse approfondie du Mode Vigie', style: Typo.carteTitre),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            actif
                ? 'La transcription des appels est confrontée au modèle '
                    'Trustline, puis abandonnée sans être enregistrée.'
                : 'Tout reste sur votre téléphone. La détection ne reconnaît '
                    'alors que des formulations exactes.',
            style: Typo.micro,
          ),
        ),
        onChanged: (valeur) async {
          valeur
              ? await consentement.accorder()
              : await consentement.refuser();
          if (mounted) setState(() {});
        },
      ),
    );
  }
}

class _CarteConfidentialite extends StatelessWidget {
  const _CarteConfidentialite();

  static const _engagements = [
    'Nous ne lisons pas votre répertoire ni vos SMS.',
    'Le Mode Vigie ne transmet ni audio ni transcription : seuls les codes des signaux détectés remontent.',
    'Vos signalements sont rattachés à un identifiant aléatoire, jamais à votre identité.',
    'Vous pouvez effacer votre historique à tout moment depuis cet écran.',
  ];

  @override
  Widget build(BuildContext context) {
    return Carte(
      fond: Palette.surVoile,
      couleurBordure: Palette.sur.withValues(alpha: 0.25),
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lock_outline_rounded,
                  size: 19, color: Palette.sur),
              const SizedBox(width: 10),
              Text('Nos engagements', style: Typo.carteTitre),
            ],
          ),
          const SizedBox(height: 14),
          for (final engagement in _engagements)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_rounded, size: 15, color: Palette.sur),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      engagement,
                      style: Typo.petit.copyWith(color: Palette.texte),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'Conforme à la loi togolaise n°2019-014 sur la protection des '
            'données à caractère personnel.',
            style: Typo.micro,
          ),
        ],
      ),
    );
  }
}

class _LigneInfo extends StatelessWidget {
  final String libelle;
  final String valeur;
  final bool copiable;

  const _LigneInfo({
    required this.libelle,
    required this.valeur,
    this.copiable = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(libelle, style: Typo.petit),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            valeur,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: Typo.micro.copyWith(
              color: Palette.texte,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (copiable)
          IconButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: valeur));
              afficherInfo(context, 'Identifiant copié.');
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            color: Palette.texteFaible,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
      ],
    );
  }
}

class _CarteCommunaute extends StatelessWidget {
  final StatistiquesCommunaute communaute;

  const _CarteCommunaute({required this.communaute});

  @override
  Widget build(BuildContext context) {
    return Carte(
      fond: Palette.surfaceCreuse,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Impact collectif', style: Typo.carteTitre),
          const SizedBox(height: 8),
          Text(
            '${communaute.signalements} signalements ont permis de suivre '
            '${communaute.numerosSuivis} numéros, dont '
            '${communaute.numerosRisqueEleve} classés à risque élevé. '
            '${communaute.analyses} analyses ont été réalisées au total.',
            style: Typo.petit,
          ),
        ],
      ),
    );
  }
}