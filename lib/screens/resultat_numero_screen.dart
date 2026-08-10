import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../models/historique.dart';
import '../models/niveau_risque.dart';
import '../models/numero.dart';
import '../services/depot.dart';
import '../theme/app_colors.dart';
import '../widgets/carte.dart';
import '../widgets/score_gauge.dart';
import '../widgets/verdict_badge.dart';

class ResultatNumeroScreen extends StatefulWidget {
  final NumeroResult resultat;
  const ResultatNumeroScreen({super.key, required this.resultat});

  @override
  State<ResultatNumeroScreen> createState() => _ResultatNumeroScreenState();
}

class _ResultatNumeroScreenState extends State<ResultatNumeroScreen> {
  @override
  void initState() {
    super.initState();
    final r = widget.resultat;
    Depot.instance.ajouterHistorique(HistoriqueItem(
      type: TypeVerification.numero,
      cible: r.numero,
      niveau: r.niveau,
      score: r.score,
      date: DateTime.now(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.resultat;

    return Scaffold(
      appBar: AppBar(title: const Text('Résultat')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Text(
                    r.numero,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  ScoreGauge(score: r.score, niveau: r.niveau),
                  const SizedBox(height: 18),
                  VerdictBadge(niveau: r.niveau),
                ],
              ),
            ),
            const SizedBox(height: 26),
            if (r.estOfficiel)
              Carte(
                fond: AppColors.safeSoft,
                bordure: AppColors.safe,
                child: Row(
                  children: [
                    const Icon(Icons.verified_rounded, color: AppColors.safe),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Numéro officiel — liste blanche',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (r.operateurOfficiel != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              r.operateurOfficiel!,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (r.estOfficiel) const SizedBox(height: 14),
            Carte(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ligne('Signalements reçus', '${r.nbSignalements}'),
                  const Divider(height: 22),
                  _ligne('Déclarants distincts', '${r.nbDeclarantsDistincts}'),
                  const Divider(height: 22),
                  _ligne(
                    'Dernier signalement',
                    r.dernierSignalement == null
                        ? 'Aucun'
                        : DateFormat('dd/MM/yyyy à HH:mm')
                            .format(r.dernierSignalement!),
                  ),
                ],
              ),
            ),
            if (r.categories.isNotEmpty) ...[
              const SizedBox(height: 22),
              const Text(
                'Catégories signalées',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: r.categories
                    .map((c) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 7),
                          decoration: BoxDecoration(
                            color: r.niveau.couleurFond,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color:
                                    r.niveau.couleur.withValues(alpha: 0.25)),
                          ),
                          child: Text(
                            c,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: r.niveau.couleur,
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ],
            const SizedBox(height: 22),
            Carte(
              fond: AppColors.primary,
              bordure: AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.lightbulb_outline_rounded,
                          color: AppColors.safe, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Ce que vous devez faire',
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
                    r.conseil,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.55,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    r.message,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: Colors.white.withValues(alpha: 0.68),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.push('/signaler', extra: r.numero),
              icon: const Icon(Icons.flag_rounded),
              label: const Text('Signaler ce numéro'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.go('/accueil'),
              child: const Text('Retour à l\'accueil'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ligne(String libelle, String valeur) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(libelle,
              style: const TextStyle(
                  fontSize: 14.5, color: AppColors.textSecondary)),
          Text(valeur,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
        ],
      );
}
