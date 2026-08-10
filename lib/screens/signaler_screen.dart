import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/signalement.dart';
import '../services/depot.dart';
import '../theme/app_colors.dart';
import '../widgets/carte.dart';

class SignalerScreen extends StatefulWidget {
  final String? cibleInitiale;
  const SignalerScreen({super.key, this.cibleInitiale});

  @override
  State<SignalerScreen> createState() => _SignalerScreenState();
}

class _SignalerScreenState extends State<SignalerScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cible =
      TextEditingController(text: widget.cibleInitiale ?? '');
  final _description = TextEditingController();
  final _montant = TextEditingController();

  TypeCible _type = TypeCible.numero;
  CategorieArnaque _categorie = CategorieArnaque.fraudeFinanciere;
  bool _envoi = false;

  @override
  void dispose() {
    _cible.dispose();
    _description.dispose();
    _montant.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _envoi = true);

    final signalement = await Depot.instance.enregistrerSignalement(
      type: _type,
      cible: _cible.text.trim(),
      categorie: _categorie,
      description:
          _description.text.trim().isEmpty ? null : _description.text.trim(),
      montantPerdu: int.tryParse(_montant.text.trim()),
    );

    if (!mounted) return;
    setState(() => _envoi = false);
    _afficherConfirmation(signalement);
  }

  void _afficherConfirmation(Signalement s) {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 34),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                color: AppColors.safeSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded,
                  color: AppColors.safe, size: 34),
            ),
            const SizedBox(height: 20),
            const Text(
              'Signalement enregistré',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Référence n° ${s.reference}\nMerci, votre signalement protège la communauté.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.55,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                context.go('/accueil');
              },
              child: const Text('Terminé'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Signaler une arnaque')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Carte(
                fond: AppColors.safeSoft,
                bordure: AppColors.safe,
                padding: const EdgeInsets.all(15),
                child: const Row(
                  children: [
                    Icon(Icons.groups_rounded, color: AppColors.safe, size: 22),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Un signalement ne suffit pas à condamner un numéro : il est pondéré par la modération et par le nombre de déclarants distincts.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const _Label('Type de contenu signalé'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TypeCible.values.map((t) {
                  final actif = t == _type;
                  return ChoiceChip(
                    label: Text(t.libelle),
                    selected: actif,
                    onSelected: (_) => setState(() => _type = t),
                    labelStyle: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: actif ? Colors.white : AppColors.textSecondary,
                    ),
                    selectedColor: AppColors.primary,
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: actif ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    showCheckmark: false,
                  );
                }).toList(),
              ),
              const SizedBox(height: 22),
              const _Label('Contenu ou numéro concerné'),
              const SizedBox(height: 10),
              TextFormField(
                controller: _cible,
                maxLines: 3,
                minLines: 1,
                decoration: const InputDecoration(
                  hintText: 'Numéro, lien ou texte du message',
                ),
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'Champ obligatoire'
                    : null,
              ),
              const SizedBox(height: 22),
              const _Label('Catégorie d\'arnaque'),
              const SizedBox(height: 10),
              DropdownButtonFormField<CategorieArnaque>(
                initialValue: _categorie,
                decoration: const InputDecoration(),
                items: CategorieArnaque.values
                    .map((c) => DropdownMenuItem(
                          value: c,
                          child: Text(c.libelle,
                              style: const TextStyle(fontSize: 14.5)),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _categorie = v!),
              ),
              const SizedBox(height: 22),
              const _Label('Montant perdu en FCFA (facultatif)'),
              const SizedBox(height: 10),
              TextFormField(
                controller: _montant,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: '0'),
              ),
              const SizedBox(height: 22),
              const _Label('Description (facultatif)'),
              const SizedBox(height: 10),
              TextFormField(
                controller: _description,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Décrivez ce qui s\'est passé...',
                ),
              ),
              const SizedBox(height: 26),
              ElevatedButton.icon(
                onPressed: _envoi ? null : _envoyer,
                icon: _envoi
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(_envoi ? 'Envoi...' : 'Envoyer le signalement'),
              ),
              const SizedBox(height: 14),
              const Text(
                'Vos signalements sont pseudonymisés. Aucune donnée de votre répertoire n\'est collectée.',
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
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String texte;
  const _Label(this.texte);

  @override
  Widget build(BuildContext context) => Text(
        texte,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      );
}
