# Marque TRUSTLINE

Tout part de `logo_source.png`, le logo fourni par la marque. C'est le seul
fichier à remplacer si l'identité évolue.

```
python tool/marque/generer.py
```

La commande réécrit, à partir de cette source unique :

| Cible | Contenu |
| --- | --- |
| `assets/marque/` | écusson et verrou complet, versions encre et claire |
| `android/.../mipmap-*` | icône héritée, avant-plan et monochrome de l'icône adaptative |
| `android/.../drawable-*` | verrou de l'écran de lancement |
| `ios/.../AppIcon.appiconset` | les quinze tailles d'icône iOS |
| `ios/.../LaunchImage.imageset` | verrou de l'écran de lancement |
| `web/` | favicon et icônes PWA, dont les variantes *maskable* |

## Pourquoi un script plutôt qu'un simple redimensionnement

Dans le logo d'origine, l'écusson ne mesure que 173 × 209 pixels. Agrandi à
1024 pour l'icône iOS, il serait franchement flou. `rendu.py` le reconstruit :
chaque encre (contour noir, « T » et mot TRUST en encre, « L » et mot LINE en
vert) est isolée sous forme de carte de couverture, agrandie en bicubique puis
**reseuillée** — le contour redevient net. Le « T » et le « L » de l'écusson,
qui sont de purs rectangles, sont redessinés exactement. L'antialiasing final
vient d'un suréchantillonnage ×4.

Séparer les encres permet aussi la variante claire : les encres sombres passent
en blanc, le vert reste vert, et le logo tient sur les fonds d'encre de
l'application.

## Couleurs relevées dans la source

| Rôle | Valeur |
| --- | --- |
| Encre (TRUST, « T ») | `#0B1F3A` |
| Vert (LINE, « L ») | `#20C77A` |
| Contour de l'écusson | `#000000` |

Ces valeurs sont reprises dans `lib/theme/palette.dart` et
`android/app/src/main/res/values/couleurs.xml`.