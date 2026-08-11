import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/consentement_vigie.dart';
import 'core/identite_appareil.dart';
import 'etat/fournisseurs.dart';
import 'routage/routeur.dart';
import 'theme/palette.dart';
import 'theme/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Palette.surface,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Dates et nombres en français (l'application n'est servie qu'en fr-FR).
  await initializeDateFormatting('fr');

  // L'identité anonyme est prête avant le premier widget : aucun écran n'a
  // ensuite à gérer son absence.
  final identite = await IdentiteAppareil.charger();
  final consentementVigie = await ConsentementVigie.charger();

  runApp(
    ProviderScope(
      overrides: [
        identiteProvider.overrideWithValue(identite),
        consentementVigieProvider.overrideWithValue(consentementVigie),
      ],
      child: const ApplicationTrustline(),
    ),
  );
}

class ApplicationTrustline extends StatelessWidget {
  const ApplicationTrustline({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'TRUSTLINE',
      debugShowCheckedModeBanner: false,
      theme: ThemeTrust.clair,
      routerConfig: routeur,
      builder: (context, enfant) => MediaQuery.withClampedTextScaling(
        // On laisse l'utilisateur grossir le texte, sans casser les écrans.
        minScaleFactor: 0.9,
        maxScaleFactor: 1.3,
        child: enfant!,
      ),
    );
  }
}