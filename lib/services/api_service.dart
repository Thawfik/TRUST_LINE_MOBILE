import '../models/analyse.dart';
import '../models/numero.dart';
import 'donnees_mock.dart';
import 'moteur_mock.dart';

/// Point de bascule unique entre les données factices et le backend réel.
///
/// Quand les endpoints seront livrés, passer [useMock] à false et implémenter
/// les appels HTTP dans les branches marquées TODO. Aucun écran ne change.
class ApiService {
  static const bool useMock =
      bool.fromEnvironment('USE_MOCK', defaultValue: true);

  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000/v1',
  );

  static Future<NumeroResult> verifierNumero(String numero) async {
    if (useMock) return DonneesMock.chercherNumero(numero);
    // TODO backend : GET $baseUrl/numero/{e164}
    throw UnimplementedError('Brancher GET /numero/{e164}');
  }

  static Future<AnalyseResult> analyserMessage(String contenu) async {
    if (useMock) return MoteurMock.analyserMessage(contenu);
    // TODO backend : POST $baseUrl/analyser
    throw UnimplementedError('Brancher POST /analyser');
  }

  static Future<AnalyseResult> verifierLien(String url) async {
    if (useMock) return MoteurMock.analyserLien(url);
    // TODO backend : POST $baseUrl/url/verifier
    throw UnimplementedError('Brancher POST /url/verifier');
  }
}
