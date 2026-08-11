import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../etat/fournisseurs.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';
import '../composants/badges.dart';
import '../composants/carte.dart';
import '../composants/lancement_analyse.dart';

/// Analyse d'un SMS ou d'un message de messagerie par le moteur de détection.
class EcranAnalyserMessage extends ConsumerStatefulWidget {
  /// Contenu pré-rempli, par exemple lors d'un partage depuis l'app SMS.
  final String? contenuInitial;

  const EcranAnalyserMessage({super.key, this.contenuInitial});

  @override
  ConsumerState<EcranAnalyserMessage> createState() =>
      _EcranAnalyserMessageState();
}

class _EcranAnalyserMessageState extends ConsumerState<EcranAnalyserMessage> {
  late final _contenu = TextEditingController(text: widget.contenuInitial ?? '');
  final _expediteur = TextEditingController();
  bool _chargement = false;

  @override
  void dispose() {
    _contenu.dispose();
    _expediteur.dispose();
    super.dispose();
  }

  Future<void> _analyser() async {
    final contenu = _contenu.text.trim();
    if (contenu.length < 8) {
      afficherErreur(context, Exception('Collez le message à analyser.'));
      return;
    }

    await executerAnalyse(
      context: context,
      ref: ref,
      majChargement: (v) => mounted ? setState(() => _chargement = v) : null,
      analyse: () => ref.read(depotAnalyseProvider).analyserMessage(
            contenu,
            expediteur: _expediteur.text.trim(),
          ),
    );
  }

  Future<void> _collerDepuisPressePapier() async {
    final donnees = await Clipboard.getData(Clipboard.kTextPlain);
    final texte = donnees?.text?.trim();
    if (!mounted) return;
    if (texte == null || texte.isEmpty) {
      afficherInfo(context, 'Le presse-papier est vide.');
      return;
    }
    setState(() => _contenu.text = texte);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analyser un message')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text('Ce message est-il une arnaque ?', style: Typo.affiche),
          const SizedBox(height: 10),
          Text(
            'SMS, WhatsApp, publication : le moteur recherche les motifs de '
            'manipulation connus et vous explique chaque signal détecté.',
            style: Typo.corps,
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _contenu,
            maxLines: 8,
            minLines: 6,
            autofocus: widget.contenuInitial == null,
            style: const TextStyle(fontSize: 15, height: 1.5),
            decoration: InputDecoration(
              hintText: 'Collez ici le contenu du message…',
              alignLabelWithHint: true,
              suffixIcon: IconButton(
                onPressed: _collerDepuisPressePapier,
                icon: const Icon(Icons.content_paste_rounded, size: 20),
                tooltip: 'Coller',
                color: Palette.texteFaible,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _expediteur,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s]')),
            ],
            decoration: const InputDecoration(
              hintText: 'Numéro de l\'expéditeur (facultatif)',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Renseigner l\'expéditeur permet de croiser le texte avec la '
              'réputation du numéro.',
              style: Typo.micro,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _chargement ? null : _analyser,
            icon: _chargement
                ? const IndicateurBouton()
                : const Icon(Icons.travel_explore_rounded, size: 20),
            label: Text(_chargement ? 'Analyse en cours…' : 'Analyser'),
          ),
          const SizedBox(height: 20),
          const Bandeau.confidentialite(
            texte: 'Le message est analysé puis conservé de façon anonyme pour '
                'améliorer la détection. Aucun numéro de votre répertoire n\'est lu.',
          ),
          const SizedBox(height: 26),
          const _CommentCaMarche(),
        ],
      ),
    );
  }
}

/// Explique le fonctionnement du moteur, sans promettre l'infaillibilité.
class _CommentCaMarche extends StatelessWidget {
  const _CommentCaMarche();

  static const _etapes = [
    (
      Icons.rule_rounded,
      'Règles explicables',
      'Une trentaine de motifs pondérés : demande de code, urgence, promesse de gain, lien suspect…',
    ),
    (
      Icons.groups_rounded,
      'Réputation communautaire',
      'Les numéros et liens contenus dans le message sont croisés avec les signalements validés.',
    ),
    (
      Icons.translate_rounded,
      'Français et éwé',
      'Le lexique couvre les deux langues, avec ou sans accents, en majuscules comme en minuscules.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Carte(
      fond: Palette.surfaceCreuse,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Comment le verdict est produit', style: Typo.carteTitre),
          const SizedBox(height: 14),
          for (final (icone, titre, texte) in _etapes) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icone, size: 18, color: Palette.accentSombre),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titre,
                        style: Typo.corpsFort.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(texte, style: Typo.micro),
                    ],
                  ),
                ),
              ],
            ),
            if (titre != _etapes.last.$2) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}