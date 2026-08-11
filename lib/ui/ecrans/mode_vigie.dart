import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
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

/// Mode Vigie — analyse d'un appel mis sur haut-parleur.
///
/// Deux niveaux, selon ce que l'utilisateur a accepté :
///
/// * **détection locale** (toujours active) — le serveur fournit les motifs,
///   la reconnaissance vocale et la comparaison tournent sur le téléphone.
///   Seuls les codes des signaux repérés remontent à la fin ;
/// * **analyse approfondie** (sur consentement explicite) — la transcription
///   est soumise au modèle entraîné, qui reconnaît des tournures que les
///   motifs littéraux laissent passer. Le serveur l'analyse en mémoire sans
///   jamais l'écrire en base.
///
/// Limite de plateforme à connaître : Android interdit à une application
/// ordinaire de capter la voix de l'interlocuteur dans l'écouteur — les
/// sources `VOICE_CALL` exigent une permission réservée aux applications
/// système. Le Mode Vigie écoute donc le **haut-parleur**, comme un son
/// ambiant. Sans haut-parleur activé, il n'entend rien.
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
  /// Période entre deux soumissions de la transcription au modèle. Assez long
  /// pour ne pas mitrailler le serveur, assez court pour alerter pendant
  /// l'appel plutôt qu'après.
  static const _periodeAnalyse = Duration(seconds: 12);

  final _micro = SpeechToText();
  final _manuel = TextEditingController();

  bool _microDisponible = false;
  bool _microVerifie = false;
  bool _modeManuel = false;
  bool _ecoute = false;
  bool _envoiEnCours = false;

  int _secondes = 0;
  Timer? _chrono;

  /// Codes des signaux repérés localement, dans l'ordre d'apparition.
  final List<String> _detectes = [];

  // -- Analyse approfondie (sur consentement) ------------------------------

  /// Transcription accumulée de l'appel. Vidée à chaque nouvelle session et
  /// jamais écrite sur le disque du téléphone.
  final StringBuffer _transcription = StringBuffer();

  Timer? _minuterieAnalyse;
  AnalyseVigie? _analyse;
  bool _analyseEnCours = false;
  String _dernierTexteAnalyse = '';

  // -- Garde-fou contre une écoute muette ----------------------------------

  /// Délai au bout duquel une écoute qui n'a produit aucun mot est considérée
  /// comme défaillante. Généreux : un correspondant peut rester silencieux au
  /// début d'un appel.
  static const _delaiSilence = Duration(seconds: 25);

  Timer? _gardeSilence;
  bool _quelqueChoseEntendu = false;
  bool _ecouteMuette = false;

  /// Vrai quand l'utilisateur a accepté l'analyse par le modèle.
  bool get _analyseApprofondie =>
      ref.read(consentementVigieProvider).accorde ?? false;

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
    _minuterieAnalyse?.cancel();
    _gardeSilence?.cancel();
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

  /// Saisie manuelle : le champ contient toujours l'intégralité du texte, on
  /// remplace donc la transcription au lieu de l'accumuler — sans quoi chaque
  /// frappe renverrait le message entier une fois de plus.
  void _surSaisieManuelle(String texte) {
    _analyserLocalement(texte);
    if (!_analyseApprofondie) return;
    _transcription
      ..clear()
      ..write(texte.trim());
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

  Future<void> _basculer() => _ecoute ? _arreter() : _demarrer();

  Future<void> _demarrer() async {
    // La question du consentement se pose une fois, avant la première écoute :
    // impossible de la poser utilement une fois l'appel commencé.
    final consentement = ref.read(consentementVigieProvider);
    if (!consentement.aRepondu) {
      final accepte = await _demanderConsentement();
      if (accepte == null || !mounted) return; // fermé sans choisir
      accepte ? await consentement.accorder() : await consentement.refuser();
      if (!mounted) return;
    }

    setState(() {
      _ecoute = true;
      _secondes = 0;
      _detectes.clear();
      _analyse = null;
      _dernierTexteAnalyse = '';
      _transcription.clear();
    });
    _chrono = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _secondes++);
    });
    if (_analyseApprofondie) {
      _minuterieAnalyse =
          Timer.periodic(_periodeAnalyse, (_) => _analyserAuServeur());
    }
    if (!_modeManuel) {
      _quelqueChoseEntendu = false;
      _gardeSilence = Timer(_delaiSilence, _signalerEcouteMuette);
      _demarrerEcoute();
    }
  }

  /// Le micro tourne mais rien n'est jamais transcrit.
  ///
  /// C'est le symptôme classique d'un appareil sans modèle vocal français
  /// hors-ligne : le moteur reste silencieux sans jamais lever d'erreur, et
  /// l'utilisateur croit être protégé alors que rien n'est analysé. Mieux vaut
  /// le dire et proposer une porte de sortie.
  void _signalerEcouteMuette() {
    if (!mounted || !_ecoute || _quelqueChoseEntendu) return;
    setState(() => _ecouteMuette = true);
  }

  Future<bool?> _demanderConsentement() => showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const _DialogueConsentement(),
      );

  /// Soumet la transcription au modèle. Silencieux en cas d'échec réseau : le
  /// Mode Vigie doit continuer à protéger avec sa détection locale plutôt que
  /// d'assommer l'utilisateur d'erreurs au milieu d'un appel.
  Future<void> _analyserAuServeur() async {
    if (!_analyseApprofondie || _analyseEnCours) return;

    final texte = _transcription.toString().trim();
    if (texte.isEmpty || texte == _dernierTexteAnalyse) return;

    _analyseEnCours = true;
    try {
      final analyse =
          await ref.read(depotVigieProvider).analyserTranscription(texte);
      if (!mounted) return;
      setState(() {
        _analyse = analyse;
        _dernierTexteAnalyse = texte;
      });
    } catch (_) {
      // Réseau coupé, serveur indisponible : on réessaiera au prochain cycle.
    } finally {
      _analyseEnCours = false;
    }
  }

  void _demarrerEcoute() {
    _micro.listen(
      onResult: _surResultat,
      listenOptions: SpeechListenOptions(
        localeId: 'fr_FR',
        partialResults: true,
        cancelOnError: false,
        // Reconnaissance strictement EMBARQUÉE tant que l'utilisateur n'a pas
        // accepté l'analyse approfondie : sans cela, Android confie l'audio au
        // moteur vocal du système, qui peut le traiter en ligne.
        //
        // C'est aussi la cause n°1 d'un Mode Vigie muet : beaucoup d'appareils
        // n'ont aucun modèle français hors-ligne installé, et le moteur reste
        // alors silencieux sans lever d'erreur. D'où le garde-fou dans
        // [_verifierQueLEcouteProduitQuelqueChose].
        onDevice: !_analyseApprofondie,
        listenFor: const Duration(minutes: 5),
        pauseFor: const Duration(seconds: 10),
      ),
    );
  }

  /// Chaque bribe reconnue : détection locale immédiate, et accumulation de la
  /// transcription quand l'utilisateur a accepté l'analyse approfondie.
  void _surResultat(SpeechRecognitionResult resultat) {
    final mots = resultat.recognizedWords;
    if (mots.trim().isNotEmpty && !_quelqueChoseEntendu) {
      _quelqueChoseEntendu = true;
      _gardeSilence?.cancel();
      if (_ecouteMuette && mounted) setState(() => _ecouteMuette = false);
    }
    _analyserLocalement(mots);

    // Les résultats partiels se répètent en s'allongeant : n'accumuler que les
    // segments définitifs évite de renvoyer dix fois la même phrase.
    if (resultat.finalResult && mots.trim().isNotEmpty && _analyseApprofondie) {
      _transcription.write('${mots.trim()} ');
    }
  }

  Future<void> _arreter() async {
    _chrono?.cancel();
    _minuterieAnalyse?.cancel();
    _gardeSilence?.cancel();
    await _micro.stop();
    if (!mounted) return;
    setState(() {
      _ecoute = false;
      _ecouteMuette = false;
    });

    // Dernière passe sur ce qui a été dit depuis le cycle précédent : la fin
    // d'un appel est souvent le moment où l'arnaqueur se découvre.
    await _analyserAuServeur();
    if (!mounted) return;

    // La transcription a fini son office : rien ne justifie de la garder.
    _transcription.clear();

    if (_detectes.isEmpty && (_analyse?.indices.isEmpty ?? true)) {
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
      // Le bilan réunit les deux détections : les motifs repérés sur le
      // téléphone et ceux que seul le modèle a vus. L'ordre d'apparition est
      // conservé, les doublons écartés.
      final codes = <String>{
        ..._detectes,
        ...?_analyse?.indices.map((i) => i.code),
      }.toList();

      final session = await ref.read(depotVigieProvider).enregistrerSession(
            dureeSecondes: _secondes,
            codesSignaux: codes,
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
        analyseApprofondie: _analyseApprofondie,
      ),
    );
  }

  // -- Interface -----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Bandeau.confidentialite(
          texte: _analyseApprofondie
              ? 'Vous seul activez le Mode Vigie. Aucun son n\'est enregistré '
                  'ni transmis : seule la transcription du texte est envoyée '
                  'pour être confrontée au modèle, analysée en mémoire puis '
                  'abandonnée. Vous pouvez revenir sur ce choix dans Profil.'
              : 'Nous n\'écoutons pas vos appels. Vous seul activez le Mode '
                  'Vigie, l\'analyse tourne sur votre téléphone, et aucun son '
                  'ni aucune parole ne quitte l\'appareil.',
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
        if (_ecouteMuette) ...[
          const SizedBox(height: 20),
          Carte(
            rail: Palette.suspect,
            enfant: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.mic_off_rounded,
                        size: 19, color: Palette.suspect),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('Rien n\'est entendu', style: Typo.carteTitre),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Le micro tourne mais aucune parole n\'a été transcrite '
                  'depuis 25 secondes. Vérifiez que le haut-parleur est bien '
                  'activé : pendant un appel, l\'application ne peut entendre '
                  'votre interlocuteur que par ce biais.',
                  style: Typo.petit,
                ),
                if (!_analyseApprofondie) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Si le problème persiste, votre téléphone n\'a sans doute '
                    'pas de reconnaissance vocale française hors-ligne. '
                    'L\'analyse approfondie utilise celle du système, qui '
                    'fonctionne dans ce cas.',
                    style: Typo.micro,
                  ),
                ],
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => setState(() {
                    _modeManuel = true;
                    _ecouteMuette = false;
                  }),
                  icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
                  label: const Text('Passer en saisie manuelle'),
                ),
              ],
            ),
          ),
        ],
        if (_modeManuel) ...[
          const SizedBox(height: 22),
          _SaisieManuelle(
            controleur: _manuel,
            actif: _ecoute,
            microVerifie: _microVerifie,
            microDisponible: _microDisponible,
            onAnalyser: _surSaisieManuelle,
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
        if (_analyseApprofondie) ...[
          const SizedBox(height: 26),
          _VerdictModele(
            analyse: _analyse,
            ecoute: _ecoute,
            enCours: _analyseEnCours,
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
        _ExplicationVigie(
          nombreSignaux: widget.catalogue.signaux.length,
          analyseApprofondie: _analyseApprofondie,
        ),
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

/// Consentement à l'analyse approfondie, demandé une seule fois.
///
/// Le texte annonce les deux transferts réellement engagés — la transcription
/// vers Trustline, et l'audio vers le moteur vocal du système — plutôt qu'un
/// seul. Un consentement qui cache la moitié de ce qu'il autorise n'en est pas
/// un.
class _DialogueConsentement extends StatelessWidget {
  const _DialogueConsentement();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Activer l\'analyse approfondie ?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'La détection sur votre téléphone ne reconnaît que des '
              'formulations exactes. Un arnaqueur qui tourne sa phrase '
              'autrement passe au travers.',
              style: Typo.corps,
            ),
            const SizedBox(height: 14),
            Text(
              'L\'analyse approfondie confronte ce qui est dit au modèle '
              'entraîné par Trustline, bien plus difficile à contourner. '
              'En l\'activant :',
              style: Typo.corps,
            ),
            const SizedBox(height: 14),
            const _PointConsentement(
              icone: Icons.cloud_upload_outlined,
              texte: 'le texte transcrit est envoyé à Trustline, analysé en '
                  'mémoire, puis abandonné — il n\'est jamais enregistré ;',
            ),
            const _PointConsentement(
              icone: Icons.record_voice_over_outlined,
              texte: 'la reconnaissance vocale de votre téléphone peut faire '
                  'appel à son service en ligne pour mieux transcrire ;',
            ),
            const _PointConsentement(
              icone: Icons.mic_none_rounded,
              texte: 'aucun son n\'est enregistré ni transmis, dans les deux '
                  'cas.',
            ),
            const SizedBox(height: 6),
            Text(
              'Vous pouvez revenir sur ce choix à tout moment depuis l\'écran '
              'Profil.',
              style: Typo.micro,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Rester sur l\'appareil'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Activer'),
        ),
      ],
    );
  }
}

class _PointConsentement extends StatelessWidget {
  final IconData icone;
  final String texte;

  const _PointConsentement({required this.icone, required this.texte});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 17, color: Palette.accentSombre),
          const SizedBox(width: 10),
          Expanded(child: Text(texte, style: Typo.petit)),
        ],
      ),
    );
  }
}

/// Verdict du modèle pendant l'appel : score, niveau et raisons.
class _VerdictModele extends StatelessWidget {
  final AnalyseVigie? analyse;
  final bool ecoute;
  final bool enCours;

  const _VerdictModele({
    required this.analyse,
    required this.ecoute,
    required this.enCours,
  });

  @override
  Widget build(BuildContext context) {
    final resultat = analyse;

    if (resultat == null) {
      return Carte(
        fond: Palette.surfaceCreuse,
        enfant: Row(
          children: [
            Icon(
              enCours ? Icons.sync_rounded : Icons.psychology_outlined,
              size: 20,
              color: Palette.texteFaible,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                ecoute
                    ? 'Le modèle analysera la conversation dans quelques '
                        'secondes…'
                    : 'L\'analyse approfondie se lancera au démarrage de la '
                        'session.',
                style: Typo.petit,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TitreSection(
          sourcil: 'Analyse approfondie',
          titre: '${resultat.score}/100 — ${resultat.niveau.libelle}',
        ),
        const SizedBox(height: 14),
        Carte(
          rail: resultat.niveau.couleur,
          enfant: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  BadgeVerdict(niveau: resultat.niveau, compact: true),
                  const Spacer(),
                  if (enCours)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              // Sans modèle chargé côté serveur, le verdict ne vient que des
              // règles : le dire plutôt que de laisser croire au contraire.
              if (!resultat.analyseMl) ...[
                const SizedBox(height: 10),
                Text(
                  'Le serveur tourne en mode règles : le modèle n\'est pas '
                  'chargé.',
                  style: Typo.micro,
                ),
              ],
              if (resultat.indices.isEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Rien de suspect dans ce qui a été dit jusqu\'ici.',
                  style: Typo.petit,
                ),
              ] else
                ...resultat.indices.map(
                  (indice) => Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.circle,
                            size: 6, color: resultat.niveau.couleur),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                indice.libelle,
                                style: Typo.petit
                                    .copyWith(color: Palette.texte),
                              ),
                              if (indice.detail.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(indice.detail, style: Typo.micro),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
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
  final bool analyseApprofondie;

  const _ExplicationVigie({
    required this.nombreSignaux,
    required this.analyseApprofondie,
  });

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
            'Le serveur envoie les $nombreSignaux motifs à surveiller. Votre '
            'téléphone transcrit ce qu\'il entend, compare le texte à ces '
            'motifs, puis oublie tout.',
            style: Typo.petit,
          ),
          if (analyseApprofondie) ...[
            const SizedBox(height: 10),
            Text(
              'L\'analyse approfondie étant activée, la transcription est en '
              'plus envoyée au modèle Trustline, qui repère les tournures que '
              'les motifs littéraux laissent passer. Le serveur la lit en '
              'mémoire et ne l\'enregistre jamais.',
              style: Typo.petit,
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'À la fin, seule la liste des signaux repérés est conservée, pour '
            'calculer un score et alimenter les statistiques anonymes.',
            style: Typo.petit,
          ),
          const SizedBox(height: 10),
          Text(
            'Android ne permet pas d\'entendre votre interlocuteur dans '
            'l\'écouteur : activez le haut-parleur pour que le Mode Vigie '
            'puisse analyser l\'appel.',
            style: Typo.micro,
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
  final bool analyseApprofondie;

  const _BilanSession({
    required this.session,
    required this.catalogue,
    required this.analyseApprofondie,
  });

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
                    analyseApprofondie
                        ? 'Aucun son n\'a été enregistré ni transmis. La '
                            'transcription envoyée au modèle a été analysée '
                            'puis abandonnée : seuls les signaux ci-dessus '
                            'sont conservés.'
                        : 'L\'analyse s\'est déroulée entièrement sur votre '
                            'téléphone. Aucun son n\'a été enregistré ni '
                            'transmis.',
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