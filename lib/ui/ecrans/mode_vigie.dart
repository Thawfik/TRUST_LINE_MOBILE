import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../donnees/modeles/vigie.dart';
import '../../etat/fournisseurs.dart';
import '../../theme/palette.dart';
import '../../theme/typographie.dart';
import '../composants/badges.dart';
import '../composants/carte.dart';
import '../composants/etats.dart';
import '../composants/formatage.dart';
import '../composants/jauge_risque.dart';
import '../composants/lancement_analyse.dart';

/// Mode Vigie — analyse d'un appel **sur le téléphone**.
///
/// Le serveur fournit les motifs à chercher ; la reconnaissance vocale et la
/// détection tournent localement. Seuls les codes des signaux repérés sont
/// envoyés à la fin, jamais l'audio ni la transcription.
class EcranModeVigie extends ConsumerWidget {
  const EcranModeVigie({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogue = ref.watch(catalogueVigieProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mode Vigie')),
      body: catalogue.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EtatErreur(
          erreur: e,
          onReessayer: () => ref.invalidate(catalogueVigieProvider),
        ),
        data: (donnees) => _VigieActive(catalogue: donnees),
      ),
    );
  }
}

class _VigieActive extends ConsumerStatefulWidget {
  final CatalogueVigie catalogue;

  const _VigieActive({required this.catalogue});

  @override
  ConsumerState<_VigieActive> createState() => _VigieActiveState();
}

class _VigieActiveState extends ConsumerState<_VigieActive>
    with SingleTickerProviderStateMixin {
  final _micro = SpeechToText();
  final _manuel = TextEditingController();

  bool _microDisponible = false;
  bool _microVerifie = false;
  bool _modeManuel = false;
  bool _ecoute = false;
  bool _envoiEnCours = false;

  int _secondes = 0;
  Timer? _chrono;

  /// Codes des signaux repérés, dans l'ordre d'apparition.
  final List<String> _detectes = [];

  late final AnimationController _pulsation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _preparerMicro();
  }

  @override
  void dispose() {
    _chrono?.cancel();
    _pulsation.dispose();
    _manuel.dispose();
    _micro.stop();
    super.dispose();
  }

  Future<void> _preparerMicro() async {
    bool disponible = false;
    try {
      disponible = await _micro.initialize(
        onStatus: (statut) {
          // Le moteur coupe l'écoute après un silence : on relance tant que
          // l'utilisateur n'a pas arrêté lui-même.
          if (statut == 'done' && _ecoute) _demarrerEcoute();
        },
        onError: (erreur) {
          if (!mounted || !_ecoute) return;
          // Une erreur permanente signifie généralement que la reconnaissance
          // embarquée est indisponible : on bascule en saisie manuelle plutôt
          // que d'envoyer l'audio sur le réseau.
          if (erreur.permanent) {
            setState(() => _modeManuel = true);
          } else {
            _demarrerEcoute();
          }
        },
      );
    } catch (_) {
      disponible = false;
    }
    if (!mounted) return;
    setState(() {
      _microDisponible = disponible;
      _microVerifie = true;
      _modeManuel = !disponible;
    });
  }

  // -- Détection locale ----------------------------------------------------

  /// Confronte un fragment de transcription au catalogue, sans rien envoyer.
  void _analyserLocalement(String fragment) {
    final texte = _normaliser(fragment);
    if (texte.isEmpty) return;

    final nouveaux = <String>[];
    for (final signal in widget.catalogue.signaux) {
      if (_detectes.contains(signal.code)) continue;
      if (signal.correspond(texte)) nouveaux.add(signal.code);
    }
    if (nouveaux.isEmpty) return;

    setState(() => _detectes.addAll(nouveaux));
  }

  /// Même normalisation que le backend : minuscules, sans accents.
  static String _normaliser(String texte) {
    const avec = 'àâäáãçéèêëíìîïñóòôöõúùûüýÿ';
    const sans = 'aaaaaceeeeiiiinooooouuuuyy';
    var resultat = texte.toLowerCase();
    for (var i = 0; i < avec.length; i++) {
      resultat = resultat.replaceAll(avec[i], sans[i]);
    }
    return resultat.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  // -- Cycle d'écoute ------------------------------------------------------

  void _basculer() => _ecoute ? _arreter() : _demarrer();

  void _demarrer() {
    setState(() {
      _ecoute = true;
      _secondes = 0;
      _detectes.clear();
    });
    _chrono = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _secondes++);
    });
    if (!_modeManuel) _demarrerEcoute();
  }

  void _demarrerEcoute() {
    _micro.listen(
      onResult: (resultat) => _analyserLocalement(resultat.recognizedWords),
      listenOptions: SpeechListenOptions(
        localeId: 'fr_FR',
        partialResults: true,
        cancelOnError: false,
        // On exige la reconnaissance EMBARQUÉE : sans cela, Android enverrait
        // l'audio au moteur vocal du système, ce qui contredirait la promesse
        // faite à l'utilisateur. Si l'appareil ne sait pas faire, l'écoute
        // échoue et l'on bascule en saisie manuelle.
        onDevice: true,
        listenFor: const Duration(minutes: 5),
        pauseFor: const Duration(seconds: 10),
      ),
    );
  }

  Future<void> _arreter() async {
    _chrono?.cancel();
    await _micro.stop();
    if (!mounted) return;
    setState(() => _ecoute = false);

    if (_detectes.isEmpty) {
      afficherInfo(
        context,
        'Aucun signal d\'arnaque détecté pendant cet appel.',
      );
      return;
    }
    await _envoyerSession();
  }

  Future<void> _envoyerSession() async {
    setState(() => _envoiEnCours = true);
    try {
      final session = await ref.read(depotVigieProvider).enregistrerSession(
            dureeSecondes: _secondes,
            codesSignaux: _detectes,
          );
      if (!mounted) return;

      ref.invalidate(accueilProvider);
      ref.invalidate(historiqueProvider);
      ref.invalidate(profilProvider);

      _afficherBilan(session);
    } catch (e) {
      if (mounted) afficherErreur(context, e);
    } finally {
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  void _afficherBilan(SessionVigie session) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (feuille) => _BilanSession(
        session: session,
        catalogue: widget.catalogue,
      ),
    );
  }

  // -- Interface -----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        const Bandeau.confidentialite(
          texte: 'Nous n\'écoutons pas vos appels. Vous seul activez le Mode '
              'Vigie, l\'analyse tourne sur votre téléphone, et aucun son ni '
              'aucune parole ne quitte l\'appareil.',
        ),
        const SizedBox(height: 28),
        Center(child: _BoutonEcoute(
          actif: _ecoute,
          occupe: _envoiEnCours,
          chrono: Format.chrono(_secondes),
          pulsation: _pulsation,
          onTap: _envoiEnCours ? null : _basculer,
        )),
        const SizedBox(height: 18),
        Center(
          child: Text(
            _texteEtat,
            textAlign: TextAlign.center,
            style: Typo.petit,
          ),
        ),
        if (_modeManuel) ...[
          const SizedBox(height: 22),
          _SaisieManuelle(
            controleur: _manuel,
            actif: _ecoute,
            microVerifie: _microVerifie,
            microDisponible: _microDisponible,
            onAnalyser: _analyserLocalement,
          ),
        ] else if (_microVerifie) ...[
          const SizedBox(height: 16),
          Center(
            child: TextButton.icon(
              onPressed: _ecoute
                  ? null
                  : () => setState(() => _modeManuel = true),
              icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
              label: const Text('Saisir le texte à la place'),
            ),
          ),
        ],
        const SizedBox(height: 26),
        TitreSection(
          sourcil: 'Détection locale',
          titre: _detectes.isEmpty
              ? 'Aucun signal'
              : '${_detectes.length} signal(aux) repéré(s)',
        ),
        const SizedBox(height: 14),
        if (_detectes.isEmpty)
          Carte(
            fond: Palette.surfaceCreuse,
            enfant: Row(
              children: [
                Icon(
                  _ecoute
                      ? Icons.graphic_eq_rounded
                      : Icons.hearing_disabled_rounded,
                  color: Palette.texteFaible,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _ecoute
                        ? 'Écoute en cours, rien de suspect pour l\'instant.'
                        : 'Le Mode Vigie est inactif. Activez le haut-parleur '
                            'puis appuyez sur le bouton.',
                    style: Typo.petit,
                  ),
                ),
              ],
            ),
          )
        else
          ..._detectes.map((code) {
            final signal = widget.catalogue.parCode(code);
            if (signal == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CarteSignal(signal: signal),
            );
          }),
        const SizedBox(height: 26),
        _ExplicationVigie(nombreSignaux: widget.catalogue.signaux.length),
      ],
    );
  }

  String get _texteEtat {
    if (_envoiEnCours) return 'Enregistrement du bilan…';
    if (_ecoute) {
      return _modeManuel
          ? 'Session en cours — collez ou tapez ce que dit l\'interlocuteur'
          : 'Analyse en cours — appuyez pour arrêter et obtenir le bilan';
    }
    if (_microVerifie && !_microDisponible) {
      return 'La reconnaissance vocale n\'est pas disponible sur cet appareil.\n'
          'Vous pouvez saisir le texte manuellement.';
    }
    return 'Activez le haut-parleur, puis appuyez pour démarrer';
  }
}

class _BoutonEcoute extends StatelessWidget {
  final bool actif;
  final bool occupe;
  final String chrono;
  final Animation<double> pulsation;
  final VoidCallback? onTap;

  const _BoutonEcoute({
    required this.actif,
    required this.occupe,
    required this.chrono,
    required this.pulsation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulsation,
      builder: (context, enfant) => Transform.scale(
        scale: actif ? 1 + pulsation.value * 0.06 : 1,
        child: enfant,
      ),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 168,
          height: 168,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: actif ? Palette.danger : Palette.encre,
            border: Border.all(
              color: (actif ? Palette.danger : Palette.encre)
                  .withValues(alpha: 0.18),
              width: 10,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (occupe)
                const SizedBox(
                  width: 34,
                  height: 34,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                  ),
                )
              else
                Icon(
                  actif ? Icons.stop_rounded : Icons.mic_rounded,
                  size: 48,
                  color: Colors.white,
                ),
              const SizedBox(height: 8),
              Text(
                actif ? chrono : 'Activer',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Repli quand la reconnaissance vocale n'est pas disponible : l'utilisateur
/// tape ou colle ce qu'il entend, la détection reste strictement locale.
class _SaisieManuelle extends StatelessWidget {
  final TextEditingController controleur;
  final bool actif;
  final bool microVerifie;
  final bool microDisponible;
  final ValueChanged<String> onAnalyser;

  const _SaisieManuelle({
    required this.controleur,
    required this.actif,
    required this.microVerifie,
    required this.microDisponible,
    required this.onAnalyser,
  });

  @override
  Widget build(BuildContext context) {
    return Carte(
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Saisie manuelle', style: Typo.carteTitre),
          const SizedBox(height: 6),
          Text(
            microVerifie && !microDisponible
                ? 'Aucun moteur de reconnaissance vocale n\'a été trouvé. '
                    'Retranscrivez ce que dit l\'interlocuteur : l\'analyse '
                    'reste faite sur votre téléphone.'
                : 'Retranscrivez ce que dit l\'interlocuteur. L\'analyse reste '
                    'faite sur votre téléphone.',
            style: Typo.micro,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controleur,
            maxLines: 3,
            enabled: actif,
            decoration: const InputDecoration(
              hintText: 'Ce que vous entendez…',
            ),
            onChanged: onAnalyser,
          ),
          if (!actif) ...[
            const SizedBox(height: 8),
            Text(
              'Démarrez une session pour activer la saisie.',
              style: Typo.micro,
            ),
          ],
        ],
      ),
    );
  }
}

class _CarteSignal extends StatelessWidget {
  final SignalVigie signal;

  const _CarteSignal({required this.signal});

  @override
  Widget build(BuildContext context) {
    return Carte(
      rail: Palette.danger,
      rembourrage: const EdgeInsets.all(15),
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: Palette.danger, size: 19),
              const SizedBox(width: 10),
              Expanded(
                child: Text(signal.libelle, style: Typo.carteTitre),
              ),
              Text(
                '+${signal.poids}',
                style: Typo.micro.copyWith(
                  color: Palette.danger,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (signal.detail.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(signal.detail, style: Typo.micro),
          ],
        ],
      ),
    );
  }
}

class _ExplicationVigie extends StatelessWidget {
  final int nombreSignaux;

  const _ExplicationVigie({required this.nombreSignaux});

  @override
  Widget build(BuildContext context) {
    return Carte(
      fond: Palette.surfaceCreuse,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Comment ça fonctionne', style: Typo.carteTitre),
          const SizedBox(height: 10),
          Text(
            'Le serveur envoie les $nombreSignaux motifs à surveiller — et rien '
            'd\'autre. Votre téléphone transcrit l\'appel, compare le texte à '
            'ces motifs, puis oublie tout. À la fin, seule la liste des '
            'signaux repérés remonte, pour calculer un score et alimenter les '
            'statistiques anonymes.',
            style: Typo.petit,
          ),
        ],
      ),
    );
  }
}

/// Bilan de fin de session : score calculé par le serveur, signaux, suite.
class _BilanSession extends StatelessWidget {
  final SessionVigie session;
  final CatalogueVigie catalogue;

  const _BilanSession({required this.session, required this.catalogue});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + MediaQuery.of(context).padding.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            JaugeRisque(
              score: session.score,
              niveau: session.niveau,
              taille: 160,
            ),
            const SizedBox(height: 6),
            BadgeVerdict(niveau: session.niveau),
            const SizedBox(height: 14),
            Text(
              'Appel de ${Format.chrono(session.dureeSecondes)} — '
              '${session.signaux.length} signal(aux) détecté(s)',
              textAlign: TextAlign.center,
              style: Typo.petit,
            ),
            const SizedBox(height: 18),
            Carte(
              fond: Palette.surfaceCreuse,
              rembourrage: const EdgeInsets.all(15),
              enfant: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final code in session.signaux)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.circle,
                              size: 6, color: session.niveau.couleur),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              catalogue.parCode(code)?.libelle ?? code,
                              style: Typo.petit.copyWith(color: Palette.texte),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    'L\'analyse s\'est déroulée entièrement sur votre '
                    'téléphone. Aucun son n\'a été enregistré ni transmis.',
                    style: Typo.micro,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                context.push('/signaler');
              },
              icon: const Icon(Icons.flag_rounded, size: 20),
              label: const Text('Signaler cet appel'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Fermer'),
            ),
          ],
        ),
      ),
    );
  }
}