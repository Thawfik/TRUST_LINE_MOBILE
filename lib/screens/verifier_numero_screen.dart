import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../widgets/carte.dart';

class VerifierNumeroScreen extends StatefulWidget {
  const VerifierNumeroScreen({super.key});

  @override
  State<VerifierNumeroScreen> createState() => _VerifierNumeroScreenState();
}

class _VerifierNumeroScreenState extends State<VerifierNumeroScreen> {
  final _controleur = TextEditingController();
  bool _chargement = false;

  static const _exemples = [
    '+228 90 11 22 33',
    '+228 70 44 55 66',
    '+228 91 77 88 99',
  ];

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  Future<void> _verifier() async {
    final saisie = _controleur.text.trim();
    if (saisie.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saisissez un numéro valide.')),
      );
      return;
    }
    setState(() => _chargement = true);
    final resultat = await ApiService.verifierNumero(saisie);
    if (!mounted) return;
    setState(() => _chargement = false);
    context.push('/resultat-numero', extra: resultat);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vérifier un numéro')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Un numéro vous appelle ou vous écrit ?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Nous interrogeons la base de signalements de la communauté et la liste blanche des numéros officiels.',
              style: TextStyle(
                fontSize: 14.5,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 26),
            TextField(
              controller: _controleur,
              keyboardType: TextInputType.phone,
              autofocus: true,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s]')),
              ],
              style: const TextStyle(fontSize: 18, letterSpacing: 0.6),
              decoration: const InputDecoration(
                hintText: '+228 90 00 00 00',
                prefixIcon: Icon(Icons.phone_rounded),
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
                  : const Icon(Icons.search_rounded),
              label: Text(_chargement ? 'Analyse en cours...' : 'Vérifier'),
            ),
            const SizedBox(height: 30),
            const Text(
              'Numéros de démonstration',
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
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                  onTap: () {
                    _controleur.text = e;
                    _verifier();
                  },
                  child: Row(
                    children: [
                      const Icon(Icons.dialpad_rounded,
                          size: 20, color: AppColors.textMuted),
                      const SizedBox(width: 12),
                      Text(
                        e,
                        style: const TextStyle(
                          fontSize: 15.5,
                          letterSpacing: 0.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.arrow_forward_rounded,
                          size: 18, color: AppColors.textMuted),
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
