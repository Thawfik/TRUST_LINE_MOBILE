import 'dart:async';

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
/// Quand Trustline est le filtre d'appels du téléphone, le numéro arrive tout
/// seul : l'utilisateur n'a rien à recopier, il voit le verdict pendant que le
/// téléphone sonne. C'est la promesse du service, et ce que fait un
/// identifiant d'appelant.
///
/// La saisie manuelle subsiste comme repli, pour les appareils qui ne savent
/// pas filtrer (Android antérieur à 10, iOS) ou quand l'utilisateur a refusé
/// le rôle. Elle n'est plus le chemin normal.
class EcranAppelEntrant extends ConsumerStatefulWidget {
  /// Numéro de l'appel, quand il est déjà connu (lien profond, test).
  final String? numero;

  const EcranAppelEntrant({super.key, this.numero});

  @override
  ConsumerState<EcranAppelEntrant> createState() => _EcranAppelEntrantState();
}

class _EcranAppelEntrantState extends ConsumerState<EcranAppelEntrant>
    with WidgetsBindingObserver {
  late final TextEditingController _saisie =
      TextEditingController(text: widget.numero ?? '');

  StreamSubscription<String>? _abonnement;

  Verdict? _verdict;
  bool _chargement = false;

  /// `null` tant que l'état du filtrage n'est pas connu : l'écran ne doit pas
  /// afficher « activez le filtrage » avant d'avoir vérifié qu'il ne l'est pas.
  bool? _filtragePrisEnCharge;
  bool _filtrageActif = false;

  /// Passe à vrai quand l'utilisateur choisit d'entrer le numéro à la main
  /// alors que le filtrage serait possible.
  bool _saisieForcee = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialiserFiltrage();

    if (widget.numero != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _verifier());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _abonnement?.cancel();
    _saisie.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState etat) {
    // L'utilisateur peut accorder le rôle depuis les réglages système : on
    // revérifie au retour plutôt que de se fier au résultat de la demande.
    if (etat == AppLifecycleState.resumed) _rafraichirEtatFiltrage();
  }

  Future<void> _initialiserFiltrage() async {
    final filtrage = ref.read(filtrageAppelsProvider);
    final prisEnCharge = await filtrage.estPrisEnCharge();
    final actif = prisEnCharge && await filtrage.filtrageActif();
    if (!mounted) return;

    setState(() {
      _filtragePrisEnCharge = prisEnCharge;
      _filtrageActif = actif;
    });

    if (!actif) return;
    _abonnement = filtrage.appelsEntrants.listen(_surAppelEntrant);

    // L'application a pu être ouverte alors que le téléphone sonnait déjà :
    // le flux n'aurait alors rien émis.
    if (widget.numero == null) {
      final enAttente = await filtrage.dernierNumero();
      if (enAttente != null && mounted) _surAppelEntrant(enAttente);
    }
  }

  Future<void> _rafraichirEtatFiltrage() async {
    final filtrage = ref.read(filtrageAppelsProvider);
    if (!(await filtrage.estPrisEnCharge())) return;

    final actif = await filtrage.filtrageActif();
    if (!mounted || actif == _filtrageActif) return;

    setState(() => _filtrageActif = actif);
    if (actif && _abonnement == null) {
      _abonnement = filtrage.appelsEntrants.listen(_surAppelEntrant);
    }
  }

  void _surAppelEntrant(String numero) {
    _saisie.text = numero;
    // Le numéro a fait son office : on ne le garde pas côté natif.
    ref.read(filtrageAppelsProvider).oublierDernierNumero();
    _verifier();
  }

  Future<void> _activerFiltrage() async {
    await ref.read(filtrageAppelsProvider).demanderActivation();
    // Le retour au premier plan déclenchera _rafraichirEtatFiltrage().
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
    if (verdict != null) {
      return _Alerte(
        verdict: verdict,
        onNouvelleRecherche: () => setState(() {
          _verdict = null;
          _saisie.clear();
        }),
      );
    }

    // Filtrage en place : plus rien à saisir, l'écran attend l'appel.
    if (_filtrageActif && !_saisieForcee) {
      return _EnVeille(
        chargement: _chargement,
        onSaisieManuelle: () => setState(() => _saisieForcee = true),
      );
    }

    // Filtrage possible mais pas encore accordé : on le propose d'abord.
    if ((_filtragePrisEnCharge ?? false) && !_saisieForcee) {
      return _ProposerFiltrage(
        onActiver: _activerFiltrage,
        onSaisieManuelle: () => setState(() => _saisieForcee = true),
      );
    }

    return _Saisie(
      controleur: _saisie,
      chargement: _chargement,
      onVerifier: _verifier,
      filtrageIndisponible: _filtragePrisEnCharge == false,
    );
  }
}

/// Trustline est le filtre d'appels : il n'y a plus rien à faire qu'attendre.
class _EnVeille extends StatelessWidget {
  final bool chargement;
  final VoidCallback onSaisieManuelle;

  const _EnVeille({required this.chargement, required this.onSaisieManuelle});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Appel entrant')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Center(
            child: Container(
              width: 120,
              height: 120,
              decoration: const BoxDecoration(
                color: Palette.surVoile,
                shape: BoxShape.circle,
              ),
              child: chargement
                  ? const Center(child: CircularProgressIndicator())
                  : const Icon(Icons.verified_user_rounded,
                      size: 58, color: Palette.sur),
            ),
          ),
          const SizedBox(height: 26),
          Text(
            chargement ? 'Vérification en cours…' : 'Protection active',
            textAlign: TextAlign.center,
            style: Typo.affiche,
          ),
          const SizedBox(height: 12),
          Text(
            'Trustline identifie désormais vos appels entrants. Dès qu\'un '
            'numéro vous appelle, il est vérifié et le verdict s\'affiche '
            'ici — vous n\'avez plus rien à saisir.',
            textAlign: TextAlign.center,
            style: Typo.corps,
          ),
          const SizedBox(height: 26),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Palette.surfaceCreuse,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.speaker_notes_off_outlined,
                    size: 18, color: Palette.texteDoux),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Trustline ne bloque et ne rejette aucun appel : la '
                    'décision de décrocher reste la vôtre. Le numéro n\'est '
                    'conservé que le temps de la vérification.',
                    style: Typo.micro,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: TextButton.icon(
              onPressed: onSaisieManuelle,
              icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
              label: const Text('Vérifier un autre numéro'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Le téléphone sait filtrer, mais l'utilisateur ne l'a pas encore accordé.
class _ProposerFiltrage extends StatelessWidget {
  final VoidCallback onActiver;
  final VoidCallback onSaisieManuelle;

  const _ProposerFiltrage({
    required this.onActiver,
    required this.onSaisieManuelle,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Appel entrant')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text('Ne recopiez plus les numéros', style: Typo.affiche),
          const SizedBox(height: 10),
          Text(
            'Autorisez Trustline à identifier vos appels : le numéro de '
            'l\'appelant sera vérifié automatiquement, pendant que le '
            'téléphone sonne.',
            style: Typo.corps,
          ),
          const SizedBox(height: 24),
          const _Argument(
            icone: Icons.bolt_rounded,
            titre: 'Immédiat',
            texte: 'Le verdict arrive avant que vous ne décrochiez.',
          ),
          const _Argument(
            icone: Icons.psychology_outlined,
            titre: 'Plus que des signalements',
            texte: 'Le numéro est confronté au modèle Trustline, pas seulement '
                'à une liste noire.',
          ),
          const _Argument(
            icone: Icons.phone_forwarded_rounded,
            titre: 'Aucun appel bloqué',
            texte: 'Trustline informe et vous laisse décider. Vos appels '
                'continuent d\'arriver normalement.',
          ),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: onActiver,
            icon: const Icon(Icons.shield_rounded, size: 20),
            label: const Text('Activer l\'identification'),
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: onSaisieManuelle,
              child: const Text('Saisir un numéro à la place'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Argument extends StatelessWidget {
  final IconData icone;
  final String titre;
  final String texte;

  const _Argument({
    required this.icone,
    required this.titre,
    required this.texte,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 20, color: Palette.accentSombre),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titre, style: Typo.carteTitre),
                const SizedBox(height: 3),
                Text(texte, style: Typo.petit),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Repli : quel numéro appelle ?
class _Saisie extends StatelessWidget {
  final TextEditingController controleur;
  final bool chargement;
  final VoidCallback onVerifier;

  /// Vrai quand l'appareil ne sait pas identifier les appels : le message
  /// d'attente promettant une vérification automatique serait alors mensonger.
  final bool filtrageIndisponible;

  const _Saisie({
    required this.controleur,
    required this.chargement,
    required this.onVerifier,
    this.filtrageIndisponible = false,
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
                    filtrageIndisponible
                        ? 'Cet appareil ne permet pas à une application '
                            'd\'identifier les appels entrants. La '
                            'vérification automatique demande Android 10 ou '
                            'plus récent.'
                        : 'Vous pouvez laisser Trustline identifier vos '
                            'appels : le numéro sera alors vérifié tout seul, '
                            'sans que vous ayez à le recopier.',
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