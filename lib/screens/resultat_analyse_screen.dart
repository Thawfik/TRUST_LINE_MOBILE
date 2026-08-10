import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/analyse.dart';
import '../models/historique.dart';
import '../models/niveau_risque.dart';
import '../services/depot.dart';
import '../theme/app_colors.dart';
import '../widgets/carte.dart';
import '../widgets/indice_tile.dart';
import '../widgets/score_gauge.dart';
import '../widgets/verdict_badge.dart';

class ResultatAnalyseScreen extends StatefulWidget {
  final AnalyseResult resultat;
  const ResultatAnalyseScreen({super.key, required this.resultat});

  @override
  State<ResultatAnalyseScreen> createState() => _ResultatAnalyseScreenState();
}

class _ResultatAnalyseScreenState extends State<ResultatAnalyseScreen> {
  @override
  void initState() {
    super.initState();
    final r = widget.resultat;
    Depot.instance.ajouterHistorique(HistoriqueItem(
      type: r.sources.isNotEmpty
          ? TypeVerification.lien
          : TypeVerification.message,
      cible: r.contenuAnalyse,
      niveau: r.niveau,
      score: r.score,
      date: DateTime.now(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.resultat;
    final estLien = r.sources.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(estLien ? 'Analyse du lien' : 'Analyse du message'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  ScoreGauge(score: r.score, niveau: r.niveau),
                  const SizedBox(height: 18),
                  VerdictBadge(niveau: r.niveau),
                  const SizedBox(height: 10),
                  Text(
                    'Confiance ${(r.confiance * 100).round()} % · analysé en ${r.dureeMs} ms',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Carte(
              padding: const EdgeInsets.all(16),
              fond: AppColors.background,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    estLien ? 'Adresse analysée' : 'Contenu analysé',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    r.contenuAnalyse,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            const Text(
              'Pourquoi ce verdict ?',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Chaque signal détecté est explicité. Aucune décision n\'est prise en boîte noire.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            if (r.indices.isEmpty)
              Carte(
                fond: AppColors.safeSoft,
                bordure: AppColors.safe,
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: AppColors.safe),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Aucun motif d\'arnaque connu détecté dans ce contenu.',
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.45,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Carte(
                child: Column(
                  children: [
                    for (var i = 0; i < r.indices.length; i++)
                      IndiceTile(indice: r.indices[i], accent: r.niveau.couleur),
                  ],
                ),
              ),
            if (estLien) ...[
              const SizedBox(height: 22),
              const Text(
                'Sources consultées',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Carte(
                child: Column(
                  children: r.sources.entries.map((e) {
                    final positif = e.value != null && e.value != 'clean';
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          Icon(
                            positif
                                ? Icons.error_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 18,
                            color: positif ? AppColors.danger : AppColors.safe,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              e.key.replaceAll('_', ' '),
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            e.value ?? 'aucun signalement',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: positif
                                  ? AppColors.danger
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
            const SizedBox(height: 22),
            Carte(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Explication',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    r.explication,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.6,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Carte(
              fond: AppColors.primary,
              bordure: AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.task_alt_rounded,
                          color: AppColors.safe, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Action recommandée',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    r.actionRecommandee,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.55,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () =>
                  context.push('/signaler', extra: r.contenuAnalyse),
              icon: const Icon(Icons.flag_rounded),
              label: const Text('Signaler cette arnaque'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.go('/accueil'),
              child: const Text('Retour à l\'accueil'),
            ),
            const SizedBox(height: 16),
            const Text(
              'Le score est une évaluation du risque, pas une vérité absolue. En cas de doute, contactez le service concerné par un canal officiel.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
