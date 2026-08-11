import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/palette.dart';

/// Coque de navigation : les quatre onglets persistants.
class Coque extends StatelessWidget {
  final StatefulNavigationShell coquille;

  const Coque({super.key, required this.coquille});

  static const _onglets = [
    (Icons.shield_outlined, Icons.shield_rounded, 'Accueil'),
    (Icons.history_rounded, Icons.history_rounded, 'Historique'),
    (Icons.campaign_outlined, Icons.campaign_rounded, 'Alertes'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: coquille,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Palette.surface,
          border: Border(top: BorderSide(color: Palette.bordure)),
          boxShadow: [
            BoxShadow(
              color: Color(0x120B1F3A),
              blurRadius: 20,
              offset: Offset(0, -6),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                for (var i = 0; i < _onglets.length; i++)
                  Expanded(
                    child: _Onglet(
                      icone: _onglets[i].$1,
                      iconeActive: _onglets[i].$2,
                      libelle: _onglets[i].$3,
                      actif: coquille.currentIndex == i,
                      onTap: () => coquille.goBranch(
                        i,
                        // Re-toucher l'onglet actif revient à sa racine.
                        initialLocation: i == coquille.currentIndex,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Onglet extends StatelessWidget {
  final IconData icone;
  final IconData iconeActive;
  final String libelle;
  final bool actif;
  final VoidCallback onTap;

  const _Onglet({
    required this.icone,
    required this.iconeActive,
    required this.libelle,
    required this.actif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final couleur = actif ? Palette.encre : Palette.texteFaible;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
              decoration: BoxDecoration(
                color: actif ? Palette.accentVoile : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(actif ? iconeActive : icone, size: 22, color: couleur),
            ),
            const SizedBox(height: 4),
            Text(
              libelle,
              style: TextStyle(
                fontSize: 11,
                fontWeight: actif ? FontWeight.w700 : FontWeight.w500,
                color: couleur,
              ),
            ),
          ],
        ),
      ),
    );
  }
}