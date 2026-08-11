# TRUSTLINE — application mobile

Application Flutter de protection contre les arnaques numériques au Togo.
**Aucune donnée n'est simulée** : chaque écran est alimenté par l'API Django du
dépôt voisin `trustline/`.

---

## Démarrage

```bash
# 1. Lancer le backend (dépôt trustline/)
python manage.py runserver

# 2. Dépendances Flutter
flutter pub get

# 3. Lancer l'application
flutter run
```

### Choisir l'API à interroger

Par défaut l'application vise la machine de développement : `10.127.93.86:8000`
sur Android (PC sur le Wi-Fi local), `127.0.0.1:8000` ailleurs. Cette adresse
change avec le réseau — plutôt que d'éditer `lib/core/config.dart`, surchargez-la
au build :

```bash
flutter run --dart-define=API_URL=http://192.168.1.20:8000/api
flutter build apk --dart-define=API_URL=https://api.trustline.tg/api
```

L'URL effective est affichée dans l'écran **Profil → Point d'accès**.

---

## Identité de l'utilisateur

Il n'y a ni inscription ni connexion. Au premier lancement l'application tire un
UUID aléatoire, le range dans `SharedPreferences` et l'envoie dans l'en-tête
`X-Device-Id` à chaque requête. Le backend s'en sert pour rattacher l'historique,
les signalements et les compteurs — sans jamais connaître l'identité réelle.

L'identifiant est visible et copiable depuis l'écran Profil.

---

## Ce que fait chaque écran

| Écran | Source des données |
|---|---|
| Démarrage | `POST /api/appareils/` — enregistre l'appareil, échoue visiblement si l'API est injoignable |
| Accueil | `GET /api/accueil/` — compteurs, alertes, conseil du jour, dernières vérifications, en un appel |
| Vérifier un numéro | `POST /api/numeros/verifier/` |
| Analyser un message | `POST /api/messages/analyser/` |
| Vérifier un lien | `POST /api/liens/analyser/` |
| Résultat | Le verdict de l'API : score, indices dépliables, explication, action |
| Signaler | `POST /api/signalements/` — renvoie une référence et la réputation recalculée |
| Mes signalements | `GET /api/signalements/mes/` — statut de modération |
| Historique | `GET /api/historique/` — paginé, filtrable, suppression par glissement |
| Alertes | `GET /api/alertes/` |
| Conseils | `GET /api/conseils/` |
| Mode Vigie | `GET /api/vigie/signaux/` puis `POST /api/vigie/sessions/` |
| Appel entrant | `POST /api/numeros/verifier/?contexte=appel` |
| Profil | `GET /api/appareils/moi/` |

---

## Mode Vigie et vie privée

Le Mode Vigie analyse un appel **sur le téléphone**. Le serveur envoie le
catalogue des motifs à surveiller ; la reconnaissance vocale du système
transcrit, l'application compare localement, puis oublie le texte. Seuls les
**codes** des signaux repérés remontent en fin de session.

La reconnaissance est demandée en mode **embarqué** (`onDevice: true`) : si
l'appareil ne sait pas transcrire hors ligne, l'écoute est refusée et
l'application bascule sur une saisie manuelle, plutôt que d'envoyer l'audio au
moteur vocal du système.

Permissions requises : `RECORD_AUDIO` (Android), `NSMicrophoneUsageDescription`
et `NSSpeechRecognitionUsageDescription` (iOS).

---

## Organisation du code

```
lib/
  core/            config, client HTTP (Dio), erreurs typées, identité appareil
  donnees/
    modeles/       lecture tolérante du JSON de l'API
    depots/        un dépôt par domaine, seul endroit qui connaît les URLs
  etat/            providers Riverpod (chargement / erreur / données)
  theme/           palette « Encre & Signal », typographie, thème Material 3
  ui/
    composants/    carte, jauge de risque, badges, états vide/erreur/squelette
    ecrans/        un fichier par écran
  routage/         table go_router

assets/marque/     écusson et verrou TRUSTLINE, en encre et en clair
tool/marque/       reconstruction des visuels depuis le logo d'origine
```

**Règle de couleur** : l'encre `#0B1F3A` et le vert `#20C77A`, les deux couleurs
du logo, habillent la marque et la navigation ; le vert, l'ambre et le rouge
sont réservés au risque. Une couleur de signal à l'écran dit toujours quelque
chose sur le danger.

Chaque couleur de signal se décline en quatre tons — aplat, ton profond pour le
texte, fond voilé, liseré. C'est ce qui permet d'écrire « Suspect » en ambre
lisible : l'aplat sert la pastille, jamais le mot.

**Identité** : le logo n'est pas redimensionné à l'aveugle. `tool/marque/`
reconstruit l'écusson à la résolution demandée puis réécrit les icônes Android,
iOS et web ainsi que les écrans de lancement :

```bash
python tool/marque/generer.py
```

---

## Qualité

```bash
flutter analyze   # doit rester à zéro problème
flutter test
```

Les tests couvrent la lecture du contrat d'API (y compris champs manquants et
niveaux de risque inconnus) et le rendu de l'écran de résultat.