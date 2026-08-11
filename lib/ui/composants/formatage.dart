import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../donnees/modeles/verdict.dart';

/// Mises en forme partagées par plusieurs écrans.
class Format {
  const Format._();

  static final _heure = DateFormat('HH:mm', 'fr');
  static final _jourHeure = DateFormat('dd/MM à HH:mm', 'fr');
  static final _dateLongue = DateFormat('d MMMM yyyy', 'fr');
  static final _montant = NumberFormat.decimalPattern('fr');

  /// Date relative pour les listes : « il y a 5 min », « hier », puis la date.
  static String relative(DateTime date) {
    final ecart = DateTime.now().difference(date);
    if (ecart.inMinutes < 1) return 'à l\'instant';
    if (ecart.inMinutes < 60) return 'il y a ${ecart.inMinutes} min';
    if (ecart.inHours < 24) return 'il y a ${ecart.inHours} h';
    if (ecart.inDays == 1) return 'hier, ${_heure.format(date)}';
    if (ecart.inDays < 7) return 'il y a ${ecart.inDays} j';
    return _jourHeure.format(date);
  }

  static String dateLongue(DateTime date) => _dateLongue.format(date);

  static String dateHeure(DateTime date) => _jourHeure.format(date);

  static String montantFcfa(int montant) => '${_montant.format(montant)} FCFA';

  /// Chronomètre du Mode Vigie.
  static String chrono(int secondes) {
    final m = (secondes ~/ 60).toString().padLeft(2, '0');
    final s = (secondes % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// Découpe un numéro togolais en paires, comme le backend le renvoie.
  static String numero(String brut) {
    final chiffres = brut.replaceAll(RegExp(r'\D'), '');
    if (chiffres.length == 8) {
      return '+228 ${_paires(chiffres)}';
    }
    if (chiffres.length == 11 && chiffres.startsWith('228')) {
      return '+228 ${_paires(chiffres.substring(3))}';
    }
    return brut;
  }

  static String _paires(String huitChiffres) => [
        for (var i = 0; i < huitChiffres.length; i += 2)
          huitChiffres.substring(i, i + 2),
      ].join(' ');

  /// Traduit un code de catégorie backend en libellé lisible.
  static String categorie(String code) => switch (code) {
        'fraude_financiere' => 'Fraude financière',
        'phishing' => 'Phishing',
        'faux_concours' => 'Faux concours',
        'faux_recrutement' => 'Faux recrutement',
        'usurpation_identite' => 'Usurpation d\'identité',
        'faux_service_client' => 'Faux service client',
        'demande_otp_pin' => 'Demande d\'OTP / PIN',
        'autre' => 'Autre',
        _ => code.replaceAll('_', ' '),
      };

  static IconData iconeVerification(TypeVerification type) => switch (type) {
        TypeVerification.numero => Icons.phone_rounded,
        TypeVerification.message => Icons.sms_rounded,
        TypeVerification.lien => Icons.link_rounded,
        TypeVerification.appel => Icons.ring_volume_rounded,
        TypeVerification.vigie => Icons.hearing_rounded,
      };

  /// Icône d'une fiche conseil, choisie par le back-office.
  static IconData iconeConseil(String nom) => switch (nom) {
        'key' => Icons.key_rounded,
        'wallet' => Icons.account_balance_wallet_rounded,
        'gift' => Icons.card_giftcard_rounded,
        'link' => Icons.link_rounded,
        'briefcase' => Icons.work_outline_rounded,
        'phone' => Icons.phone_rounded,
        'lock' => Icons.lock_outline_rounded,
        _ => Icons.shield_outlined,
      };
}