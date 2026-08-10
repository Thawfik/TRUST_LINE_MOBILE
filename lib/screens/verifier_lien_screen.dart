import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../widgets/carte.dart';

class VerifierLienScreen extends StatefulWidget {
  const VerifierLienScreen({super.key});

  @override
  State<VerifierLienScreen> createState() => _VerifierLienScreenState();
}

class _VerifierLienScreenState extends State<VerifierLienScreen> {
  final _controleur = TextEditingController();
  bool _chargement = false;

  static const _exemples = [
    'http://tmoney-verification-tg.xyz/login',
    'https://bit.ly/compte-securise',
    'https://www.service-officiel.tg',
  ];

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  Future<void> _verifier() async {
    final url = _controleur.text.trim();
    if (url.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saisissez une adresse à vérifier.')),
      );
      return;
    }
    setState(() => _chargement = true);
    final resultat = await ApiService.verifierLien(url);
    if (!mounted) return;
    setState(() => _chargement = false);
    context.push('/resultat-analyse', extra: resultat);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vérifier un lien')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ce lien est-il sûr ?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Nous examinons le domaine, l\'extension, les redirections et les sources publiques de renseignement sur les menaces.',
              style: TextStyle(
                fontSize: 14.5,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _controleur,
              keyboardType: TextInputType.url,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'https://...',
                prefixIcon: Icon(Icons.link_rounded),
              ),
              onSubmitted: (_) => _verifier(),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _chargement ? null : _verifier,
              icon: _chargement
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : const Icon(Icons.shield_rounded),
              label: Text(_chargement ? 'Analyse en cours...' : 'Vérifier le lien'),
            ),
            const SizedBox(height: 30),
            const Text(
              'Liens de démonstration',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 12),
            ..._exemples.map(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Carte(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  onTap: () {
                    _controleur.text = e;
                    _verifier();
                  },
                  child: Row(
                    children: [
                      const Icon(Icons.public_rounded,
                          size: 19, color: AppColors.textMuted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          e,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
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
