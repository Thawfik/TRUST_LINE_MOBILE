import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../donnees/modeles/niveau_risque.dart';
import '../../donnees/modeles/verdict.dart';
import '../../etat/fournisseurs.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';
import '../composants/formatage.dart';
import '../composants/lancement_analyse.dart';
import '../composants/marque.dart';

/// Alerte d'appel entrant.
///
/// Reproduit ce que verra l'utilisateur quand un numéro signalé l'appellera :
/// un plein écran coloré par le niveau de risque, deux gestes possibles. Le
/// verdict vient de l'API, pas d'un scénario écrit d'avance.
///
/// Dans la version native Android, cet écran sera déclenché par le
/// `CallScreeningService` avec le numéro de l'appel entrant.
class EcranAppelEntrant extends ConsumerStatefulWidget {
  /// Numéro de l'appel, quand il est déjà connu.
  final String? numero;

  const EcranAppelEntrant({super.key, this.numero});

  @override
  ConsumerState<EcranAppelEntrant> createState() => _EcranAppelEntrantState();
}

class _EcranAppelEntrantState extends ConsumerState<EcranAppelEntrant> {
  late final TextEditingController _saisie =
      TextEditingController(text: widget.numero ?? '');
  Verdict? _verdict;
  bool _chargement = false;

  @override
  void initState() {
    super.initState();
    if (widget.numero != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _verifier());
    }
  }

  @override
  void dispose() {
    _saisie.dispose();
    super.dispose();
  }

  Future<void> _verifier() async {
    final numero = _saisie.text.trim();
    if (numero.replaceAll(RegExp(r'\D'), '').length < 6) {
      afficherErreur(context, Exception('Saisissez le numéro qui vous appelle.'));
      return;
    }

    setState(() => _chargement = true);
    try {
      final verdict = await ref
          .read(depotAnalyseProvider)
          .verifierNumero(numero, contexteAppel: true);
      if (!mounted) return;

      ref.invalidate(accueilProvider);
      ref.invalidate(historiqueProvider);
      setState(() => _verdict = verdict);
    } catch (e) {
      if (mounted) afficherErreur(context, e);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final verdict = _verdict;
    return verdict == null
        ? _Saisie(
            controleur: _saisie,
            chargement: _chargement,
            onVerifier: _verifier,
          )
        : _Alerte(
            verdict: verdict,
            onNouvelleRecherche: () => setState(() {
              _verdict = null;
              _saisie.clear();
            }),
          );
  }
}

/// Étape 1 : quel numéro appelle ?
class _Saisie extends StatelessWidget {
  final TextEditingController controleur;
  final bool chargement;
  final VoidCallback onVerifier;

  const _Saisie({
    required this.controleur,
    required this.chargement,
    required this.onVerifier,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Appel entrant')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text('Qui vous appelle ?', style: Typo.affiche),
          const SizedBox(height: 10),
          Text(
            'Saisissez le numéro affiché sur votre écran d\'appel. Vous verrez '
            'immédiatement s\'il est signalé, avant même de décrocher.',
            style: Typo.corps,
          ),
          const SizedBox(height: 26),
          TextField(
            controller: controleur,
            keyboardType: TextInputType.phone,
            autofocus: true,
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
              prefixIcon: Icon(Icons.ring_volume_rounded, size: 20),
            ),
            onSubmitted: (_) => onVerifier(),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: chargement ? null : onVerifier,
            icon: chargement
                ? const IndicateurBouton()
                : const Icon(Icons.shield_rounded, size: 20),
            label: Text(chargement ? 'Vérification…' : 'Vérifier l\'appelant'),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Palette.surfaceCreuse,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    size: 18, color: Palette.texteDoux),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Sur Android, cette vérification se déclenchera '
                    'automatiquement à chaque appel entrant une fois '
                    'TRUSTLINE autorisé à filtrer les appels.',
                    style: Typo.micro,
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

/// Étape 2 : le verdict, en plein écran.
class _Alerte extends StatelessWidget {
  final Verdict verdict;
  final VoidCallback onNouvelleRecherche;

  const _Alerte({required this.verdict, required this.onNouvelleRecherche});

  Color get _fond => switch (verdict.niveau) {
        NiveauRisque.eleve => Palette.danger,
        NiveauRisque.suspect => Palette.suspect,
        NiveauRisque.faible => Palette.sur,
        NiveauRisque.inconnu => Palette.neutre,
      };

  String get _titre => switch (verdict.niveau) {
        NiveauRisque.eleve => 'NUMÉRO DANGEREUX',
        NiveauRisque.suspect => 'NUMÉRO SUSPECT',
        NiveauRisque.faible => verdict.estListeBlanche
            ? 'NUMÉRO OFFICIEL'
            : 'AUCUN SIGNALEMENT',
        NiveauRisque.inconnu => 'NON CONCLUANT',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fond,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          child: Column(
            children: [
              _Marque(),
              const SizedBox(height: 34),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(verdict.niveau.icone,
                    color: Colors.white, size: 50),
              ),
              const SizedBox(height: 24),
              Text(
                _titre,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                verdict.numeroFormate ?? verdict.cible,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 22),
              Expanded(
                child: SingleChildScrollView(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(
                          verdict.explication,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            height: 1.55,
                          ),
                        ),
                        if (verdict.categories.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            verdict.categories
                                .map(Format.categorie)
                                .join(' · '),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        const Divider(color: Colors.white24, height: 1),
                        const SizedBox(height: 16),
                        Text(
                          verdict.actionRecommandee,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _Bouton(
                      icone: Icons.info_outline_rounded,
                      libelle: 'Détail',
                      fond: Colors.white.withValues(alpha: 0.18),
                      texte: Colors.white,
                      onTap: () => context.push('/resultat', extra: verdict),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Bouton(
                      icone: Icons.flag_rounded,
                      libelle: 'Signaler',
                      fond: Colors.white,
                      texte: _fond,
                      onTap: () => context.push('/signaler', extra: verdict),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: onNouvelleRecherche,
                child: const Text(
                  'Vérifier un autre numéro',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Marque extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 7, 16, 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Ecusson(taille: 18, clair: true),
          SizedBox(width: 8),
          MotMarque(taille: 12),
        ],
      ),
    );
  }
}

class _Bouton extends StatelessWidget {
  final IconData icone;
  final String libelle;
  final Color fond;
  final Color texte;
  final VoidCallback onTap;

  const _Bouton({
    required this.icone,
    required this.libelle,
    required this.fond,
    required this.texte,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: fond,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, color: texte, size: 19),
              const SizedBox(width: 8),
              Text(
                libelle,
                style: TextStyle(
                  color: texte,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}