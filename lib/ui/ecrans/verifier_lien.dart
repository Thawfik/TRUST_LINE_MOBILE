import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../etat/fournisseurs.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';
import '../composants/badges.dart';
import '../composants/carte.dart';
import '../composants/lancement_analyse.dart';

/// Analyse d'une adresse web avant de l'ouvrir.
class EcranVerifierLien extends ConsumerStatefulWidget {
  /// Adresse pré-remplie, par exemple extraite d'un message analysé.
  final String? valeurInitiale;

  const EcranVerifierLien({super.key, this.valeurInitiale});

  @override
  ConsumerState<EcranVerifierLien> createState() => _EcranVerifierLienState();
}

class _EcranVerifierLienState extends ConsumerState<EcranVerifierLien> {
  late final _saisie = TextEditingController(text: widget.valeurInitiale ?? '');
  bool _chargement = false;

  @override
  void dispose() {
    _saisie.dispose();
    super.dispose();
  }

  Future<void> _verifier() async {
    final url = _saisie.text.trim();
    if (url.length < 4 || !url.contains('.')) {
      afficherErreur(
        context,
        Exception('Saisissez une adresse valide (ex. exemple.tg/page).'),
      );
      return;
    }

    await executerAnalyse(
      context: context,
      ref: ref,
      majChargement: (v) => mounted ? setState(() => _chargement = v) : null,
      analyse: () => ref.read(depotAnalyseProvider).verifierLien(url),
    );
  }

  Future<void> _coller() async {
    final donnees = await Clipboard.getData(Clipboard.kTextPlain);
    final texte = donnees?.text?.trim();
    if (!mounted) return;
    if (texte == null || texte.isEmpty) {
      afficherInfo(context, 'Le presse-papier est vide.');
      return;
    }
    setState(() => _saisie.text = texte);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vérifier un lien')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text('Ce lien est-il sûr ?', style: Typo.affiche),
          const SizedBox(height: 10),
          Text(
            'Nous examinons le domaine, l\'extension, les techniques '
            'd\'obfuscation et les signalements reçus sur cette adresse.',
            style: Typo.corps,
          ),
          const SizedBox(height: 26),
          TextField(
            controller: _saisie,
            keyboardType: TextInputType.url,
            autofocus: widget.valeurInitiale == null,
            autocorrect: false,
            textInputAction: TextInputAction.go,
            style: const TextStyle(fontSize: 15),
            decoration: InputDecoration(
              hintText: 'https://…',
              prefixIcon: const Icon(Icons.link_rounded, size: 20),
              suffixIcon: IconButton(
                onPressed: _coller,
                icon: const Icon(Icons.content_paste_rounded, size: 20),
                tooltip: 'Coller',
                color: Palette.texteFaible,
              ),
            ),
            onSubmitted: (_) => _verifier(),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _chargement ? null : _verifier,
            icon: _chargement
                ? const IndicateurBouton()
                : const Icon(Icons.shield_rounded, size: 20),
            label: Text(_chargement ? 'Analyse en cours…' : 'Analyser le lien'),
          ),
          const SizedBox(height: 20),
          const Bandeau.avertissement(
            texte: 'N\'ouvrez pas le lien avant de l\'avoir vérifié. Une page de '
                'phishing peut être identique au vrai site.',
          ),
          const SizedBox(height: 28),
          const _CeQueNousRegardons(),
        ],
      ),
    );
  }
}

class _CeQueNousRegardons extends StatelessWidget {
  const _CeQueNousRegardons();

  static const _criteres = [
    'Le domaine réellement enregistré, distinct de ce que le lien affiche',
    'Les extensions gratuites massivement utilisées pour le phishing',
    'Les raccourcisseurs qui masquent la destination',
    'Les caractères de tromperie : « @ », punycode, sous-domaines empilés',
    'Les marques locales utilisées hors de leur domaine officiel',
    'Les signalements déjà reçus sur cette adresse',
  ];

  @override
  Widget build(BuildContext context) {
    return Carte(
      fond: Palette.surfaceCreuse,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ce que nous regardons', style: Typo.carteTitre),
          const SizedBox(height: 12),
          for (final critere in _criteres)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(Icons.circle,
                        size: 5, color: Palette.accentSombre),
                  ),
                  const SizedBox(width: 11),
                  Expanded(child: Text(critere, style: Typo.petit)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}