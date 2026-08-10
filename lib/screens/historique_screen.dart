import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/historique.dart';
import '../models/niveau_risque.dart';
import '../services/depot.dart';
import '../theme/app_colors.dart';
import '../widgets/carte.dart';
import '../widgets/etat_vide.dart';
import '../widgets/verdict_badge.dart';

class HistoriqueScreen extends StatelessWidget {
  const HistoriqueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historique')),
      body: AnimatedBuilder(
        animation: Depot.instance,
        builder: (context, _) {
          final items = Depot.instance.historique;
          if (items.isEmpty) {
            return const EtatVide(
              icone: Icons.history_rounded,
              titre: 'Aucune vérification',
              message:
                  'Vos analyses de numéros, messages et liens apparaîtront ici.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _tuile(items[i]),
          );
        },
      ),
    );
  }

  Widget _tuile(HistoriqueItem h) {
    return Carte(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: h.niveau.couleurFond,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(_icone(h.type), size: 19, color: h.niveau.couleur),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      h.type.libelle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      h.cible,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              VerdictBadge(niveau: h.niveau, compact: true),
              const SizedBox(width: 10),
              Text(
                '${h.score}/100',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: h.niveau.couleur,
                ),
              ),
              const Spacer(),
              Text(
                DateFormat('dd/MM · HH:mm').format(h.date),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _icone(TypeVerification t) {
    switch (t) {
      case TypeVerification.numero:
        return Icons.phone_rounded;
      case TypeVerification.message:
        return Icons.sms_rounded;
      case TypeVerification.lien:
        return Icons.link_rounded;
      case TypeVerification.appel:
        return Icons.ring_volume_rounded;
      case TypeVerification.vigie:
        return Icons.hearing_rounded;
    }
  }
}
