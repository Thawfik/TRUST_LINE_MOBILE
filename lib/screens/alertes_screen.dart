import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/donnees_mock.dart';
import '../theme/app_colors.dart';
import '../widgets/carte.dart';
import '../widgets/verdict_badge.dart';

class AlertesScreen extends StatelessWidget {
  const AlertesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final alertes = DonneesMock.alertes;

    return Scaffold(
      appBar: AppBar(title: const Text('Alertes en cours')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Carte(
            fond: AppColors.primary,
            bordure: AppColors.primary,
            child: Row(
              children: [
                const Icon(Icons.campaign_rounded,
                    color: AppColors.safe, size: 26),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Intelligence collective',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Campagnes détectées à partir des signalements de la communauté.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ...alertes.map(
            (a) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Carte(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        VerdictBadge(niveau: a.niveau, compact: true),
                        const Spacer(),
                        Text(
                          DateFormat('dd/MM · HH:mm').format(a.date),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      a.titre,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      a.description,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.55,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.flag_rounded,
                            size: 15, color: AppColors.textMuted),
                        const SizedBox(width: 6),
                        Text(
                          '${a.nbSignalements} signalements',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (a.cible != null) ...[
                          const SizedBox(width: 16),
                          const Icon(Icons.route_rounded,
                              size: 15, color: AppColors.textMuted),
                          const SizedBox(width: 6),
                          Text(
                            a.cible!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
