import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/api_service.dart';
import '../services/donnees_mock.dart';
import '../theme/app_colors.dart';
import '../widgets/carte.dart';

class AnalyserMessageScreen extends StatefulWidget {
  /// Contenu pré-rempli, par exemple lors d'un partage depuis l'app SMS.
  final String? contenuInitial;
  const AnalyserMessageScreen({super.key, this.contenuInitial});

  @override
  State<AnalyserMessageScreen> createState() => _AnalyserMessageScreenState();
}

class _AnalyserMessageScreenState extends State<AnalyserMessageScreen> {
  late final TextEditingController _controleur =
      TextEditingController(text: widget.contenuInitial ?? '');
  final _expediteur = TextEditingController();
  bool _chargement = false;

  @override
  void dispose() {
    _controleur.dispose();
    _expediteur.dispose();
    super.dispose();
  }

  Future<void> _analyser() async {
    final contenu = _controleur.text.trim();
    if (contenu.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Collez le message à analyser.')),
      );
      return;
    }
    setState(() => _chargement = true);
    final resultat = await ApiService.analyserMessage(contenu);
    if (!mounted) return;
    setState(() => _chargement = false);
    context.push('/resultat-analyse', extra: resultat);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analyser un message')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Collez le message suspect',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'SMS, message WhatsApp, publication : le moteur recherche les motifs de manipulation connus et vous explique chaque signal détecté.',
              style: TextStyle(
                fontSize: 14.5,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _controleur,
              maxLines: 7,
              autofocus: widget.contenuInitial == null,
              decoration: const InputDecoration(
                hintText: 'Collez ici le contenu du message...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _expediteur,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                hintText: 'Expéditeur (facultatif)',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _chargement ? null : _analyser,
              icon: _chargement
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : const Icon(Icons.travel_explore_rounded),
              label: Text(_chargement ? 'Analyse en cours...' : 'Analyser'),
            ),
            const SizedBox(height: 26),
            Carte(
              onTap: () {
                setState(() => _controleur.text = DonneesMock.messageDemo);
              },
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.suspect.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.bolt_rounded,
                        color: AppColors.suspect, size: 21),
                  ),
                  const SizedBox(width: 13),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Charger le message de démonstration',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Exemple réel de faux gain de tombola',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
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
}
