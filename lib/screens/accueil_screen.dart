import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/depot.dart';
import '../services/donnees_mock.dart';
import '../theme/app_colors.dart';
import '../widgets/action_tuile.dart';
import '../widgets/carte.dart';
import '../widgets/verdict_badge.dart';

class AccueilScreen extends StatelessWidget {
  const AccueilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final depot = Depot.instance;

    return Scaffold(
      body: AnimatedBuilder(
        animation: depot,
        builder: (context, _) {
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _enTete(context, depot)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const _TitreSection('Que voulez-vous vérifier ?'),
                    const SizedBox(height: 14),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.02,
                      children: [
                        ActionTuile(
                          icone: Icons.phone_in_talk_rounded,
                          titre: 'Un numéro',
                          sousTitre: 'Vérifier la réputation d\'un numéro',
                          couleur: AppColors.primary,
                          onTap: () => context.push('/verifier-numero'),
                        ),
                        ActionTuile(
                          icone: Icons.sms_rounded,
                          titre: 'Un message',
                          sousTitre: 'Analyser un SMS ou une conversation',
                          couleur: AppColors.suspect,
                          onTap: () => context.push('/analyser-message'),
                        ),
                        ActionTuile(
                          icone: Icons.link_rounded,
                          titre: 'Un lien',
                          sousTitre: 'Détecter un site frauduleux',
                          couleur: AppColors.danger,
                          onTap: () => context.push('/verifier-lien'),
                        ),
                        ActionTuile(
                          icone: Icons.flag_rounded,
                          titre: 'Signaler',
                          sousTitre: 'Protéger la communauté',
                          couleur: AppColors.safe,
                          onTap: () => context.push('/signaler'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    const _TitreSection('Protection active'),
                    const SizedBox(height: 14),
                    Carte(
                      onTap: () => context.push('/mode-vigie'),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.safe.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(Icons.hearing_rounded,
                                color: AppColors.safe),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Mode Vigie',
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary)),
                                SizedBox(height: 3),
                                Text(
                                  'Analyse locale d\'un appel, activée par vous seul',
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              color: AppColors.textMuted),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Carte(
                      onTap: () => context.push('/appel-entrant'),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.danger.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(Icons.ring_volume_rounded,
                                color: AppColors.danger),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Alerte appel entrant',
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary)),
                                SizedBox(height: 3),
                                Text(
                                  'Simuler un appel provenant d\'un numéro signalé',
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              color: AppColors.textMuted),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const _TitreSection('Alertes en cours'),
                        TextButton(
                          onPressed: () => context.go('/alertes'),
                          child: const Text('Tout voir'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...DonneesMock.alertes.take(2).map(
                          (a) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Carte(
                              onTap: () => context.go('/alertes'),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  VerdictBadge(niveau: a.niveau, compact: true),
                                  const SizedBox(height: 10),
                                  Text(
                                    a.titre,
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    a.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.45,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/conseils'),
                      icon: const Icon(Icons.menu_book_rounded, size: 20),
                      label: const Text('Conseils de sécurité'),
                    ),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _enTete(BuildContext context, Depot depot) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 26),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(26),
          bottomRight: Radius.circular(26),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.shield_rounded, color: AppColors.safe, size: 26),
              const SizedBox(width: 9),
              const Text(
                'TOGOSHIELD',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => context.push('/conseils'),
                icon: const Icon(Icons.help_outline_rounded,
                    color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Vous êtes protégé',
            style: TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Vérifiez avant de faire confiance.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 14.5,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              _stat('${depot.nbVerifications}', 'Vérifications'),
              _separateur(),
              _stat('${depot.nbMenacesBloquees}', 'Menaces'),
              _separateur(),
              _stat('${depot.nbSignalements}', 'Signalements'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String valeur, String libelle) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              valeur,
              style: const TextStyle(
                color: AppColors.safe,
                fontSize: 23,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              libelle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.62),
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      );

  Widget _separateur() => Container(
        width: 1,
        height: 32,
        color: Colors.white.withValues(alpha: 0.15),
        margin: const EdgeInsets.symmetric(horizontal: 14),
      );
}

class _TitreSection extends StatelessWidget {
  final String texte;
  const _TitreSection(this.texte);

  @override
  Widget build(BuildContext context) => Text(
        texte,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      );
}
