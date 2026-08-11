import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../donnees/modeles/niveau_risque.dart';
import '../../donnees/modeles/verdict.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';
import '../composants/badges.dart';
import '../composants/carte.dart';
import '../composants/formatage.dart';
import '../composants/jauge_risque.dart';
import '../composants/lancement_analyse.dart';
import '../composants/tuile_indice.dart';

/// Écran de verdict, commun aux trois types d'analyse.
///
/// La structure ne change jamais — score, verdict, pourquoi, quoi faire —
/// seuls les blocs propres à un numéro ou à un lien s'ajoutent. L'utilisateur
/// apprend la lecture une fois pour toutes.
class EcranResultat extends StatelessWidget {
  final Verdict verdict;

  const EcranResultat({super.key, required this.verdict});

  String get _titreEcran => switch (verdict.type) {
        TypeVerification.numero => 'Vérification du numéro',
        TypeVerification.appel => 'Appel entrant',
        TypeVerification.lien => 'Analyse du lien',
        _ => 'Analyse du message',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titreEcran),
        actions: [
          IconButton(
            tooltip: 'Copier le verdict',
            icon: const Icon(Icons.copy_rounded, size: 20),
            onPressed: () => _copier(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 34),
        children: [
          _Sommet(verdict: verdict),
          const SizedBox(height: 24),
          if (verdict.estListeBlanche) ...[
            _BlocListeBlanche(organisation: verdict.organisation),
            const SizedBox(height: 14),
          ],
          _BlocCible(verdict: verdict),
          if (verdict.type == TypeVerification.numero ||
              verdict.type == TypeVerification.appel) ...[
            const SizedBox(height: 14),
            _BlocReputation(verdict: verdict),
          ],
          const SizedBox(height: 28),
          const TitreSection(
            sourcil: 'Transparence',
            titre: 'Pourquoi ce verdict ?',
          ),
          const SizedBox(height: 6),
          Text(
            'Chaque signal détecté est explicité, avec son poids dans le score. '
            'Touchez une ligne pour en savoir plus.',
            style: Typo.petit,
          ),
          const SizedBox(height: 14),
          _BlocIndices(verdict: verdict),
          const SizedBox(height: 22),
          _BlocExplication(texte: verdict.explication),
          const SizedBox(height: 14),
          _BlocAction(texte: verdict.actionRecommandee, niveau: verdict.niveau),
          if (verdict.categories.isNotEmpty) ...[
            const SizedBox(height: 22),
            _BlocCategories(categories: verdict.categories),
          ],
          if (verdict.liensExtraits.isNotEmpty ||
              verdict.numerosExtraits.isNotEmpty) ...[
            const SizedBox(height: 22),
            _BlocElementsExtraits(verdict: verdict),
          ],
          const SizedBox(height: 28),
          ElevatedButton.icon(
            onPressed: () => context.push('/signaler', extra: verdict),
            icon: const Icon(Icons.flag_rounded, size: 20),
            label: const Text('Signaler cette arnaque'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => context.go('/accueil'),
            child: const Text('Retour à l\'accueil'),
          ),
          const SizedBox(height: 20),
          Text(
            'Le score est une évaluation du risque, pas une vérité absolue. En '
            'cas de doute, contactez le service concerné par un canal officiel '
            'que vous choisissez vous-même.',
            textAlign: TextAlign.center,
            style: Typo.micro,
          ),
        ],
      ),
    );
  }

  void _copier(BuildContext context) {
    final lignes = [
      'TRUSTLINE — ${verdict.niveau.libelle} (${verdict.score}/100)',
      verdict.titreCible,
      '',
      ...verdict.indices.map((i) => '• ${i.libelle}'),
      '',
      verdict.actionRecommandee,
    ];
    Clipboard.setData(ClipboardData(text: lignes.join('\n')));
    afficherInfo(context, 'Verdict copié.');
  }
}

/// Jauge, badge et métadonnées de l'analyse.
///
/// Le tout est posé sur un panneau teinté du niveau de risque : le verdict se
/// lit avant même que l'œil ait fait le point sur le chiffre.
class _Sommet extends StatelessWidget {
  final Verdict verdict;

  const _Sommet({required this.verdict});

  @override
  Widget build(BuildContext context) {
    final niveau = verdict.niveau;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        color: niveau.couleurVoilee,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: niveau.couleurLisere),
      ),
      child: Column(
        children: [
          JaugeRisque(score: verdict.score, niveau: niveau),
          const SizedBox(height: 8),
          BadgeVerdict(niveau: niveau),
          const SizedBox(height: 10),
          Text(
            niveau.accroche,
            textAlign: TextAlign.center,
            style: Typo.corpsFort.copyWith(fontSize: 15.5),
          ),
          const SizedBox(height: 8),
          Text(
            'Confiance ${(verdict.confiance * 100).round()} % · '
            'analysé en ${verdict.dureeMs} ms',
            style: Typo.micro.copyWith(color: Palette.texteDoux),
          ),
        ],
      ),
    );
  }
}

class _BlocListeBlanche extends StatelessWidget {
  final String? organisation;

  const _BlocListeBlanche({required this.organisation});

  @override
  Widget build(BuildContext context) {
    return Carte(
      fond: Palette.surVoile,
      couleurBordure: Palette.sur.withValues(alpha: 0.3),
      enfant: Row(
        children: [
          const Icon(Icons.verified_rounded, color: Palette.sur, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Numéro officiel — liste blanche',
                    style: Typo.carteTitre),
                if (organisation != null) ...[
                  const SizedBox(height: 3),
                  Text(organisation!, style: Typo.petit),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Rappel de ce qui a été soumis.
class _BlocCible extends StatelessWidget {
  final Verdict verdict;

  const _BlocCible({required this.verdict});

  String get _sourcil => switch (verdict.type) {
        TypeVerification.numero || TypeVerification.appel => 'Numéro vérifié',
        TypeVerification.lien => 'Adresse analysée',
        _ => 'Contenu analysé',
      };

  @override
  Widget build(BuildContext context) {
    final estNumero = verdict.type == TypeVerification.numero ||
        verdict.type == TypeVerification.appel;

    return Carte(
      fond: Palette.surfaceCreuse,
      rembourrage: const EdgeInsets.all(16),
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_sourcil.toUpperCase(), style: Typo.sourcil),
          const SizedBox(height: 8),
          SelectableText(
            verdict.titreCible,
            maxLines: estNumero ? 1 : 6,
            style: estNumero
                ? Typo.titre.copyWith(letterSpacing: 0.8)
                : Typo.corpsFort.copyWith(fontSize: 14.5, height: 1.5),
          ),
          if (verdict.domaine != null && verdict.domaine!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.dns_rounded,
                    size: 15, color: Palette.texteFaible),
                const SizedBox(width: 8),
                Text('Domaine réel : ', style: Typo.micro),
                Expanded(
                  child: Text(
                    verdict.domaine!,
                    style: Typo.micro.copyWith(
                      color: Palette.texte,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Chiffres de réputation d'un numéro.
class _BlocReputation extends StatelessWidget {
  final Verdict verdict;

  const _BlocReputation({required this.verdict});

  @override
  Widget build(BuildContext context) {
    return Carte(
      enfant: Column(
        children: [
          _Ligne(
            libelle: 'Signalements reçus',
            valeur: '${verdict.nombreSignalements}',
          ),
          const Divider(height: 24),
          _Ligne(
            libelle: 'Déclarants distincts',
            valeur: '${verdict.nombreDeclarants}',
            aide: 'Un signalement isolé ne suffit jamais à classer un numéro '
                'en risque élevé.',
          ),
          const Divider(height: 24),
          _Ligne(
            libelle: 'Dernier signalement',
            valeur: verdict.dernierSignalement == null
                ? 'Aucun'
                : Format.dateHeure(verdict.dernierSignalement!),
          ),
        ],
      ),
    );
  }
}

class _Ligne extends StatelessWidget {
  final String libelle;
  final String valeur;
  final String? aide;

  const _Ligne({required this.libelle, required this.valeur, this.aide});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(libelle, style: Typo.petit.copyWith(fontSize: 14)),
            Text(valeur, style: Typo.corpsFort),
          ],
        ),
        if (aide != null) ...[
          const SizedBox(height: 5),
          Text(aide!, style: Typo.micro),
        ],
      ],
    );
  }
}

class _BlocIndices extends StatelessWidget {
  final Verdict verdict;

  const _BlocIndices({required this.verdict});

  @override
  Widget build(BuildContext context) {
    if (!verdict.aDesIndices) {
      return Carte(
        fond: Palette.surVoile,
        couleurBordure: Palette.sur.withValues(alpha: 0.3),
        enfant: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Palette.sur, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Aucun motif d\'arnaque connu détecté dans ce contenu.',
                style: Typo.petit.copyWith(color: Palette.texte),
              ),
            ),
          ],
        ),
      );
    }

    return Carte(
      rembourrage: const EdgeInsets.symmetric(horizontal: 18),
      enfant: Column(
        children: [
          for (var i = 0; i < verdict.indices.length; i++)
            TuileIndice(
              indice: verdict.indices[i],
              accent: verdict.niveau.couleur,
              accentTexte: verdict.niveau.couleurProfonde,
              dernier: i == verdict.indices.length - 1,
            ),
        ],
      ),
    );
  }
}

class _BlocExplication extends StatelessWidget {
  final String texte;

  const _BlocExplication({required this.texte});

  @override
  Widget build(BuildContext context) {
    if (texte.isEmpty) return const SizedBox.shrink();
    return Carte(
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ce qu\'il faut comprendre', style: Typo.carteTitre),
          const SizedBox(height: 9),
          Text(texte, style: Typo.corps),
        ],
      ),
    );
  }
}

/// Le geste concret à faire maintenant — bloc le plus visible de l'écran.
class _BlocAction extends StatelessWidget {
  final String texte;
  final NiveauRisque niveau;

  const _BlocAction({required this.texte, required this.niveau});

  @override
  Widget build(BuildContext context) {
    if (texte.isEmpty) return const SizedBox.shrink();
    return Carte(
      degrade: Palette.degradeEncre,
      couleurBordure: Palette.encreClaire,
      ombres: Palette.ombreRelief,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(niveau.icone, color: Palette.accent, size: 19),
              const SizedBox(width: 9),
              Text(
                'À FAIRE MAINTENANT',
                style: Typo.sourcil.copyWith(color: Palette.accent),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            texte,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15.5,
              height: 1.55,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _BlocCategories extends StatelessWidget {
  final List<String> categories;

  const _BlocCategories({required this.categories});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('CATÉGORIES IDENTIFIÉES', style: Typo.sourcil),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final code in categories)
              Etiquette(texte: Format.categorie(code)),
          ],
        ),
      ],
    );
  }
}

/// Numéros et liens repérés dans un message : chacun est vérifiable d'un geste.
class _BlocElementsExtraits extends StatelessWidget {
  final Verdict verdict;

  const _BlocElementsExtraits({required this.verdict});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('REPÉRÉ DANS LE MESSAGE', style: Typo.sourcil),
        const SizedBox(height: 10),
        for (final numero in verdict.numerosExtraits)
          _LigneExtraite(
            icone: Icons.phone_rounded,
            valeur: Format.numero(numero),
            action: 'Vérifier',
            onTap: () => context.push('/verifier-numero', extra: numero),
          ),
        for (final lien in verdict.liensExtraits)
          _LigneExtraite(
            icone: Icons.link_rounded,
            valeur: lien,
            action: 'Analyser',
            onTap: () => context.push('/verifier-lien', extra: lien),
          ),
      ],
    );
  }
}

class _LigneExtraite extends StatelessWidget {
  final IconData icone;
  final String valeur;
  final String action;
  final VoidCallback onTap;

  const _LigneExtraite({
    required this.icone,
    required this.valeur,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Carte(
        rembourrage: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onTap,
        enfant: Row(
          children: [
            Icon(icone, size: 17, color: Palette.texteFaible),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                valeur,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Typo.petit.copyWith(color: Palette.texte),
              ),
            ),
            Text(
              action,
              style: Typo.micro.copyWith(
                color: Palette.accentSombre,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}