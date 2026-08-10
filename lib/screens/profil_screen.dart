import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/api_service.dart';
import '../services/depot.dart';
import '../theme/app_colors.dart';
import '../widgets/carte.dart';

class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final depot = Depot.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: AnimatedBuilder(
        animation: depot,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Carte(
              fond: AppColors.primary,
              bordure: AppColors.primary,
              child: Column(
                children: [
                  Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person_rounded,
                        color: Colors.white, size: 34),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Utilisateur anonyme',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Aucune donnée personnelle collectée',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _stat('${depot.nbVerifications}', 'Vérifications'),
                      _stat('${depot.nbMenacesBloquees}', 'Menaces'),
                      _stat('${depot.nbSignalements}', 'Signalements'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const _Titre('Sécurité et confidentialité'),
            const SizedBox(height: 12),
            _tuile(
              icone: Icons.lock_outline_rounded,
              titre: 'Politique de confidentialité',
              sousTitre: 'Données minimisées, traitement local privilégié',
              onTap: () => _dialogue(
                context,
                'Politique de confidentialité',
                'TOGOSHIELD n\'aspire pas votre carnet d\'adresses. La base de réputation repose uniquement sur les signalements volontaires, les sources publiques de renseignement sur les menaces et les numéros officiellement publiés par les opérateurs.\n\nLe Mode Vigie fonctionne par activation volontaire. L\'audio n\'est ni enregistré ni transmis.\n\nLes numéros soumis sont pseudonymisés avant stockage.',
              ),
            ),
            _tuile(
              icone: Icons.gavel_rounded,
              titre: 'Conformité',
              sousTitre: 'Loi togolaise n°2019-014 sur les données personnelles',
              onTap: () => _dialogue(
                context,
                'Conformité',
                'Le prototype est conçu autour du consentement explicite, de la minimisation des données et du traitement local lorsque c\'est possible.\n\nL\'interception automatique des appels et l\'aspiration des répertoires ont été volontairement exclues du périmètre.',
              ),
            ),
            _tuile(
              icone: Icons.menu_book_rounded,
              titre: 'Conseils de sécurité',
              sousTitre: 'Cinq réflexes essentiels',
              onTap: () => context.push('/conseils'),
            ),
            const SizedBox(height: 22),
            const _Titre('Application'),
            const SizedBox(height: 12),
            Carte(
              child: Column(
                children: [
                  _ligne('Version', '1.0.0 — prototype'),
                  const Divider(height: 22),
                  _ligne('Source des données',
                      ApiService.useMock ? 'Données de démonstration' : 'API en direct'),
                  const Divider(height: 22),
                  _ligne('Point d\'accès', ApiService.baseUrl),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Carte(
              fond: AppColors.suspectSoft,
              bordure: AppColors.suspect,
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded,
                      color: AppColors.suspect, size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Version de démonstration. Les verdicts sont produits par un moteur de règles local et ne reflètent pas encore la base nationale de signalements.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String valeur, String libelle) => Expanded(
        child: Column(
          children: [
            Text(
              valeur,
              style: const TextStyle(
                color: AppColors.safe,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              libelle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.62),
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      );

  Widget _tuile({
    required IconData icone,
    required String titre,
    required String sousTitre,
    required VoidCallback onTap,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Carte(
          padding: const EdgeInsets.all(16),
          onTap: onTap,
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icone, size: 20, color: AppColors.primary),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titre,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sousTitre,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textMuted),
            ],
          ),
        ),
      );

  Widget _ligne(String libelle, String valeur) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(libelle,
              style: const TextStyle(
                  fontSize: 14, color: AppColors.textSecondary)),
          Flexible(
            child: Text(
              valeur,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      );

  void _dialogue(BuildContext context, String titre, String contenu) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(titre, style: const TextStyle(fontSize: 18)),
        content: SingleChildScrollView(
          child: Text(
            contenu,
            style: const TextStyle(
                fontSize: 14, height: 1.6, color: AppColors.textSecondary),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
}

class _Titre extends StatelessWidget {
  final String texte;
  const _Titre(this.texte);

  @override
  Widget build(BuildContext context) => Text(
        texte,
        style: const TextStyle(
          fontSize: 16.5,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      );
}
