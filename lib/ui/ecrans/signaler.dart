import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../donnees/modeles/signalement.dart';
import '../../donnees/modeles/verdict.dart';
import '../../etat/fournisseurs.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';
import '../composants/badges.dart';
import '../composants/carte.dart';
import '../composants/lancement_analyse.dart';

/// Signalement communautaire.
///
/// Ouvert depuis un résultat d'analyse, le formulaire est pré-rempli : le type
/// de cible et le contenu viennent du verdict, l'utilisateur n'a plus qu'à
/// confirmer la catégorie.
class EcranSignaler extends ConsumerStatefulWidget {
  final Verdict? verdict;
  final String? cibleInitiale;

  const EcranSignaler({super.key, this.verdict, this.cibleInitiale});

  @override
  ConsumerState<EcranSignaler> createState() => _EcranSignalerState();
}

class _EcranSignalerState extends ConsumerState<EcranSignaler> {
  final _cleFormulaire = GlobalKey<FormState>();
  late final TextEditingController _cible;
  final _commentaire = TextEditingController();
  final _montant = TextEditingController();

  late TypeCible _type;
  late CategorieArnaque _categorie;
  bool _envoi = false;

  @override
  void initState() {
    super.initState();
    final verdict = widget.verdict;
    _cible = TextEditingController(
      text: verdict?.numero ?? verdict?.cible ?? widget.cibleInitiale ?? '',
    );
    _type = _typeDepuisVerdict(verdict);
    _categorie = _categorieDepuisVerdict(verdict);
  }

  /// Le type de cible découle de ce qui vient d'être analysé.
  static TypeCible _typeDepuisVerdict(Verdict? verdict) =>
      switch (verdict?.type) {
        TypeVerification.numero || TypeVerification.appel => TypeCible.numero,
        TypeVerification.lien => TypeCible.lien,
        TypeVerification.message => TypeCible.sms,
        _ => TypeCible.numero,
      };

  /// La première catégorie détectée par le moteur est proposée par défaut.
  static CategorieArnaque _categorieDepuisVerdict(Verdict? verdict) {
    final premiere = verdict?.categories.firstOrNull;
    if (premiere == null) return CategorieArnaque.fraudeFinanciere;
    return CategorieArnaque.depuisCode(premiere);
  }

  @override
  void dispose() {
    _cible.dispose();
    _commentaire.dispose();
    _montant.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    if (!_cleFormulaire.currentState!.validate()) return;
    setState(() => _envoi = true);

    try {
      final accuse = await ref.read(depotSignalementsProvider).creer(
            type: _type,
            cible: _cible.text.trim(),
            categorie: _categorie,
            commentaire: _commentaire.text.trim(),
            montantPerdu: int.tryParse(
              _montant.text.replaceAll(RegExp(r'\D'), ''),
            ),
          );
      if (!mounted) return;

      // La réputation de la cible et les compteurs viennent de changer.
      ref.invalidate(accueilProvider);
      ref.invalidate(profilProvider);
      ref.invalidate(mesSignalementsProvider);

      _afficherAccuse(accuse);
    } catch (e) {
      if (mounted) afficherErreur(context, e);
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  void _afficherAccuse(AccuseSignalement accuse) {
    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      builder: (feuille) => _FeuilleAccuse(accuse: accuse),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Signaler une arnaque')),
      body: Form(
        key: _cleFormulaire,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const Bandeau(
              icone: Icons.groups_rounded,
              texte: 'Un signalement isolé ne condamne pas un numéro : le score '
                  'tient compte du nombre de déclarants distincts, de la '
                  'fraîcheur des signalements et de la modération.',
            ),
            const SizedBox(height: 24),
            const _Etiquette('Type de contenu signalé'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in TypeCible.values)
                  ChoiceChip(
                    label: Text(type.libelle),
                    selected: _type == type,
                    onSelected: (_) => setState(() => _type = type),
                    labelStyle: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _type == type ? Colors.white : Palette.texteDoux,
                    ),
                    side: BorderSide(
                      color: _type == type ? Palette.encre : Palette.bordure,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            const _Etiquette('Numéro, lien ou contenu concerné'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _cible,
              minLines: 1,
              maxLines: 4,
              keyboardType: _type == TypeCible.numero
                  ? TextInputType.phone
                  : TextInputType.text,
              decoration: const InputDecoration(
                hintText: 'Ce que vous souhaitez signaler',
              ),
              validator: (v) => (v == null || v.trim().length < 3)
                  ? 'Indiquez ce que vous signalez.'
                  : null,
            ),
            const SizedBox(height: 24),
            const _Etiquette('Catégorie d\'arnaque'),
            const SizedBox(height: 10),
            DropdownButtonFormField<CategorieArnaque>(
              initialValue: _categorie,
              isExpanded: true,
              decoration: const InputDecoration(),
              items: [
                for (final categorie in CategorieArnaque.values)
                  DropdownMenuItem(
                    value: categorie,
                    child: Text(
                      categorie.libelle,
                      style: const TextStyle(fontSize: 14.5),
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _categorie = v!),
            ),
            const SizedBox(height: 24),
            const _Etiquette('Montant perdu en FCFA (facultatif)'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _montant,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                hintText: 'Laissez vide si vous n\'avez rien perdu',
                prefixIcon: Icon(Icons.payments_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 24),
            const _Etiquette('Ce qui s\'est passé (facultatif)'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _commentaire,
              maxLines: 4,
              maxLength: 1000,
              decoration: const InputDecoration(
                hintText: 'Le déroulé aide la modération à qualifier le cas…',
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _envoi ? null : _envoyer,
              icon: _envoi
                  ? const IndicateurBouton()
                  : const Icon(Icons.send_rounded, size: 20),
              label: Text(_envoi ? 'Envoi…' : 'Envoyer le signalement'),
            ),
            const SizedBox(height: 16),
            Text(
              'Votre signalement est rattaché à un identifiant anonyme, jamais à '
              'votre identité ni à votre numéro.',
              textAlign: TextAlign.center,
              style: Typo.micro,
            ),
          ],
        ),
      ),
    );
  }
}

class _Etiquette extends StatelessWidget {
  final String texte;

  const _Etiquette(this.texte);

  @override
  Widget build(BuildContext context) =>
      Text(texte, style: Typo.corpsFort.copyWith(fontSize: 14.5));
}

/// Accusé de réception : référence à conserver et réputation mise à jour.
class _FeuilleAccuse extends StatelessWidget {
  final AccuseSignalement accuse;

  const _FeuilleAccuse({required this.accuse});

  @override
  Widget build(BuildContext context) {
    final reputation = accuse.reputation;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        26,
        24,
        24 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: const BoxDecoration(
              color: Palette.surVoile,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded, color: Palette.sur, size: 32),
          ),
          const SizedBox(height: 18),
          Text('Signalement enregistré', style: Typo.titre),
          const SizedBox(height: 10),
          Text(
            accuse.message,
            textAlign: TextAlign.center,
            style: Typo.petit,
          ),
          const SizedBox(height: 20),
          Carte(
            fond: Palette.surfaceCreuse,
            rembourrage: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            enfant: Row(
              children: [
                const Icon(Icons.confirmation_number_outlined,
                    size: 18, color: Palette.texteFaible),
                const SizedBox(width: 12),
                Expanded(child: Text('Référence', style: Typo.petit)),
                SelectableText(
                  accuse.signalement.reference,
                  style: Typo.corpsFort.copyWith(letterSpacing: 0.5),
                ),
              ],
            ),
          ),
          if (reputation != null) ...[
            const SizedBox(height: 10),
            Carte(
              rembourrage: const EdgeInsets.all(16),
              enfant: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('RÉPUTATION MISE À JOUR', style: Typo.sourcil),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          reputation.numeroFormate,
                          style: Typo.corpsFort.copyWith(letterSpacing: 0.5),
                        ),
                      ),
                      Text(
                        '${reputation.score}/100',
                        style: Typo.corpsFort,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${reputation.nombreSignalements} signalement(s) au total.',
                    style: Typo.micro,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.go('/profil/signalements');
            },
            child: const Text('Voir mes signalements'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.go('/accueil');
            },
            child: const Text('Terminé'),
          ),
        ],
      ),
    );
  }
}

extension _PremierOuNul<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}