import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/historique.dart';
import '../models/niveau_risque.dart';
import '../services/depot.dart';
import '../theme/app_colors.dart';

/// Simulation de l'overlay affiché lorsqu'un appel provient d'un numéro
/// signalé. Dans la version native, cet écran sera déclenché par le
/// CallScreeningService Android.
class AppelEntrantScreen extends StatefulWidget {
  const AppelEntrantScreen({super.key});

  @override
  State<AppelEntrantScreen> createState() => _AppelEntrantScreenState();
}

class _AppelEntrantScreenState extends State<AppelEntrantScreen> {
  static const numero = '+228 90 11 22 33';

  @override
  void initState() {
    super.initState();
    Depot.instance.ajouterHistorique(HistoriqueItem(
      type: TypeVerification.appel,
      cible: numero,
      niveau: NiveauRisque.eleve,
      score: 87,
      date: DateTime.now(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.danger,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 34),
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.shield_rounded, color: Colors.white, size: 17),
                    SizedBox(width: 8),
                    Text(
                      'TOGOSHIELD',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 46),
              Container(
                width: 108,
                height: 108,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.gpp_bad_rounded,
                    color: Colors.white, size: 56),
              ),
              const SizedBox(height: 28),
              const Text(
                'NUMÉRO SUSPECT',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                numero,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  children: [
                    Text(
                      'Ce numéro a été signalé 27 fois par 21 personnes distinctes.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.5,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Faux agent · Fraude financière · Demande de code',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const Text(
                'Ne communiquez jamais votre code PIN ou OTP.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: _bouton(
                      icone: Icons.call_end_rounded,
                      libelle: 'Raccrocher',
                      fond: Colors.white,
                      texte: AppColors.danger,
                      onTap: () => context.pop(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _bouton(
                      icone: Icons.flag_rounded,
                      libelle: 'Signaler',
                      fond: Colors.white.withValues(alpha: 0.18),
                      texte: Colors.white,
                      onTap: () => context.push('/signaler', extra: numero),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bouton({
    required IconData icone,
    required String libelle,
    required Color fond,
    required Color texte,
    required VoidCallback onTap,
  }) {
    return Material(
      color: fond,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, color: texte, size: 20),
              const SizedBox(width: 8),
              Text(
                libelle,
                style: TextStyle(
                  color: texte,
                  fontSize: 15.5,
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
