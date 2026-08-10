import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/historique.dart';
import '../models/niveau_risque.dart';
import '../services/depot.dart';
import '../services/donnees_mock.dart';
import '../theme/app_colors.dart';
import '../widgets/carte.dart';

/// Mode Vigie — activation volontaire, analyse locale, aucun audio conservé.
class ModeVigieScreen extends StatefulWidget {
  const ModeVigieScreen({super.key});

  @override
  State<ModeVigieScreen> createState() => _ModeVigieScreenState();
}

class _ModeVigieScreenState extends State<ModeVigieScreen>
    with SingleTickerProviderStateMixin {
  bool _actif = false;
  int _secondes = 0;
  final List<String> _signaux = [];
  Timer? _timer;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  void _basculer() {
    if (_actif) {
      _arreter();
    } else {
      _demarrer();
    }
  }

  void _demarrer() {
    setState(() {
      _actif = true;
      _secondes = 0;
      _signaux.clear();
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        _secondes++;
        // Simulation : un signal apparaît toutes les 3 secondes.
        final attendus = (_secondes / 3).floor();
        while (_signaux.length < attendus &&
            _signaux.length < DonneesMock.signauxVigie.length) {
          _signaux.add(DonneesMock.signauxVigie[_signaux.length]);
        }
      });
    });
  }

  void _arreter() {
    _timer?.cancel();
    setState(() => _actif = false);
    if (_signaux.isEmpty) return;

    final score = (_signaux.length * 19).clamp(0, 100);
    Depot.instance.ajouterHistorique(HistoriqueItem(
      type: TypeVerification.vigie,
      cible: 'Appel analysé — ${_signaux.length} signaux détectés',
      niveau: NiveauRisqueX.fromScore(score),
      score: score,
      date: DateTime.now(),
    ));

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 34),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.gpp_bad_rounded,
                    color: AppColors.danger, size: 26),
                const SizedBox(width: 10),
                Text(
                  'Appel à risque — ${_signaux.length} signaux',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'L\'analyse s\'est déroulée entièrement sur votre téléphone. Aucun son n\'a été enregistré ni transmis.',
              style: TextStyle(
                fontSize: 14,
                height: 1.55,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                context.push('/signaler');
              },
              icon: const Icon(Icons.flag_rounded),
              label: const Text('Signaler cet appel'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Fermer'),
            ),
          ],
        ),
      ),
    );
  }

  String get _chrono {
    final m = (_secondes ~/ 60).toString().padLeft(2, '0');
    final s = (_secondes % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mode Vigie')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Carte(
              fond: AppColors.safeSoft,
              bordure: AppColors.safe,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lock_rounded, color: AppColors.safe, size: 20),
                      SizedBox(width: 9),
                      Text(
                        'Traitement 100 % local',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Nous n\'écoutons pas vos appels. Vous seul activez le Mode Vigie, l\'analyse tourne sur votre téléphone, et aucun son ne quitte l\'appareil.',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            Center(
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (context, child) {
                  final echelle = _actif ? 1 + _pulse.value * 0.08 : 1.0;
                  return Transform.scale(scale: echelle, child: child);
                },
                child: GestureDetector(
                  onTap: _basculer,
                  child: Container(
                    width: 172,
                    height: 172,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _actif ? AppColors.danger : AppColors.primary,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _actif ? Icons.stop_rounded : Icons.mic_rounded,
                          size: 52,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _actif ? _chrono : 'Activer',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Center(
              child: Text(
                _actif
                    ? 'Analyse en cours — appuyez pour arrêter'
                    : 'Activez le haut-parleur, puis appuyez',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 30),
            const Text(
              'Signaux détectés',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            if (_signaux.isEmpty)
              Carte(
                child: Row(
                  children: [
                    Icon(
                      _actif
                          ? Icons.graphic_eq_rounded
                          : Icons.hearing_disabled_rounded,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _actif
                            ? 'Écoute en cours, aucun signal pour l\'instant.'
                            : 'Aucun signal. Le Mode Vigie est inactif.',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._signaux.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Carte(
                    fond: AppColors.dangerSoft,
                    bordure: AppColors.danger,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: AppColors.danger, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            s,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
