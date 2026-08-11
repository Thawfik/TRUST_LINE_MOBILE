import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../donnees/modeles/verdict.dart';
import '../../etat/fournisseurs.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';
import '../composants/badges.dart';
import '../composants/carte.dart';
import '../composants/lancement_analyse.dart';

/// Vérification d'un numéro de téléphone auprès de la base de réputation.
class EcranVerifierNumero extends ConsumerStatefulWidget {
  /// Numéro pré-rempli, par exemple repéré dans un message analysé.
  final String? valeurInitiale;

  const EcranVerifierNumero({super.key, this.valeurInitiale});

  @override
  ConsumerState<EcranVerifierNumero> createState() =>
      _EcranVerifierNumeroState();
}

class _EcranVerifierNumeroState extends ConsumerState<EcranVerifierNumero> {
  late final _saisie = TextEditingController(text: widget.valeurInitiale ?? '');
  bool _chargement = false;

  @override
  void dispose() {
    _saisie.dispose();
    super.dispose();
  }

  Future<void> _verifier() async {
    final numero = _saisie.text.trim();
    if (numero.replaceAll(RegExp(r'\D'), '').length < 6) {
      afficherErreur(
        context,
        Exception('Saisissez un numéro complet (au moins 6 chiffres).'),
      );
      return;
    }

    await executerAnalyse(
      context: context,
      ref: ref,
      majChargement: (v) => mounted ? setState(() => _chargement = v) : null,
      analyse: () => ref.read(depotAnalyseProvider).verifierNumero(numero),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Les numéros déjà vérifiés servent de raccourcis, sans rien inventer.
    final recents = ref
        .watch(historiqueProvider)
        .valueOrNull
        ?.elements
        .where((v) => v.type == TypeVerification.numero)
        .take(3)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Vérifier un numéro')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text('Ce numéro est-il fiable ?', style: Typo.affiche),
          const SizedBox(height: 10),
          Text(
            'Nous interrogeons la liste blanche des numéros officiels et la base '
            'de signalements de la communauté.',
            style: Typo.corps,
          ),
          const SizedBox(height: 26),
          TextField(
            controller: _saisie,
            keyboardType: TextInputType.phone,
            autofocus: widget.valeurInitiale == null,
            textInputAction: TextInputAction.search,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s]')),
            ],
            style: const TextStyle(
              fontSize: 19,
              letterSpacing: 1,
              fontWeight: FontWeight.w600,
            ),
            decoration: const InputDecoration(
              hintText: '+228 90 00 00 00',
              prefixIcon: Icon(Icons.phone_rounded, size: 20),
            ),
            onSubmitted: (_) => _verifier(),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _chargement ? null : _verifier,
            icon: _chargement
                ? const IndicateurBouton()
                : const Icon(Icons.search_rounded, size: 20),
            label: Text(_chargement ? 'Vérification…' : 'Vérifier le numéro'),
          ),
          const SizedBox(height: 20),
          const Bandeau(
            icone: Icons.info_outline_rounded,
            texte: 'Un numéro absent de la base n\'est pas pour autant sûr : les '
                'escrocs changent de numéro en permanence.',
          ),
          if (recents != null && recents.isNotEmpty) ...[
            const SizedBox(height: 30),
            const TitreSection(
              sourcil: 'Récemment',
              titre: 'Vos dernières recherches',
            ),
            const SizedBox(height: 12),
            ...recents.map(
              (v) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Carte(
                  rembourrage: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  onTap: () {
                    _saisie.text = v.resume;
                    _verifier();
                  },
                  enfant: Row(
                    children: [
                      const Icon(Icons.history_rounded,
                          size: 18, color: Palette.texteFaible),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          v.resume,
                          style: Typo.corpsFort.copyWith(letterSpacing: 0.4),
                        ),
                      ),
                      BadgeVerdict(niveau: v.niveau, compact: true),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
