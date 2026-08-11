"""Genere tous les fichiers image de la marque TRUSTLINE.

    python tool/marque/generer.py

Ecrit les ressources Flutter (`assets/marque/`), les icones et ecrans de
lancement Android et iOS, ainsi que les icones web. Tout part de
`logo_source.png` : c'est le seul fichier a remplacer si la marque evolue.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image

import rendu
from rendu import ENCRES_CLAIRES, ENCRES_ORIGINE, ENCRES_PLEINES, carre, ecusson, logo

PROJET = Path(__file__).resolve().parents[2]

# Fond des icones : le meme degre d'encre que l'en-tete de l'application.
FOND_ICONE = ((17, 44, 77), (9, 26, 48))
FOND_PLAT = (11, 31, 58)

# Densites Android et leur facteur par rapport au mdpi.
DENSITES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}

# Largeur du verrou sur les ecrans de lancement natifs, en dp / points. La
# meme valeur est reprise cote Flutter (`largeurVerrouLancement`) : le logo ne
# bouge donc pas au passage du splash systeme a l'ecran de demarrage.
LARGEUR_LANCEMENT = 220


def ecrire(image: Image.Image, chemin: Path, opaque: bool = False) -> None:
    chemin.parent.mkdir(parents=True, exist_ok=True)
    if opaque:
        fond = Image.new("RGB", image.size, FOND_PLAT)
        fond.paste(image, (0, 0), image)
        image = fond
    image.save(chemin)
    print(" ", chemin.relative_to(PROJET), image.size)


# --------------------------------------------------------------------------
# Ressources Flutter
# --------------------------------------------------------------------------
def assets_flutter() -> None:
    print("assets Flutter")
    base = PROJET / "assets" / "marque"
    ecrire(ecusson(512), base / "ecusson.png")
    ecrire(ecusson(512, ENCRES_CLAIRES), base / "ecusson_clair.png")
    ecrire(logo(320), base / "logo.png")
    ecrire(logo(320, ENCRES_CLAIRES), base / "logo_clair.png")


# --------------------------------------------------------------------------
# Android
# --------------------------------------------------------------------------
def android() -> None:
    print("Android")
    res = PROJET / "android" / "app" / "src" / "main" / "res"

    for densite, k in DENSITES.items():
        # Icone heritee (Android < 8) : tuile arrondie, ecusson clair dessus.
        cote = round(48 * k)
        ecrire(
            carre(ecusson(round(cote * 0.62), ENCRES_CLAIRES), cote,
                  fond=FOND_ICONE, rayon=0.22),
            res / f"mipmap-{densite}" / "ic_launcher.png",
        )

        # Icone adaptative (Android >= 8) : 108 dp, dont seuls les 66 dp
        # centraux sont garantis visibles.
        cote = round(108 * k)
        ecrire(
            carre(ecusson(round(cote * 0.50), ENCRES_CLAIRES), cote),
            res / f"mipmap-{densite}" / "ic_launcher_avant.png",
        )
        ecrire(
            carre(ecusson(round(cote * 0.50), ENCRES_PLEINES), cote),
            res / f"mipmap-{densite}" / "ic_launcher_mono.png",
        )

        # Verrou complet de l'ecran de lancement.
        ecrire(
            logo(round(LARGEUR_LANCEMENT * k * 209 / 577), ENCRES_CLAIRES),
            res / f"drawable-{densite}" / "logo_demarrage.png",
        )


# --------------------------------------------------------------------------
# iOS
# --------------------------------------------------------------------------
ICONES_IOS = {
    "Icon-App-20x20@1x.png": 20,
    "Icon-App-20x20@2x.png": 40,
    "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@1x.png": 29,
    "Icon-App-29x29@2x.png": 58,
    "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@1x.png": 40,
    "Icon-App-40x40@2x.png": 80,
    "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120,
    "Icon-App-60x60@3x.png": 180,
    "Icon-App-76x76@1x.png": 76,
    "Icon-App-76x76@2x.png": 152,
    "Icon-App-83.5x83.5@2x.png": 167,
    "Icon-App-1024x1024@1x.png": 1024,
}

def ios() -> None:
    print("iOS")
    xcassets = PROJET / "ios" / "Runner" / "Assets.xcassets"

    for nom, cote in ICONES_IOS.items():
        # iOS applique lui-meme le masque arrondi : l'icone reste carree et
        # opaque, sans canal alpha.
        ecrire(
            carre(ecusson(round(cote * 0.62), ENCRES_CLAIRES), cote, fond=FOND_ICONE),
            xcassets / "AppIcon.appiconset" / nom,
            opaque=True,
        )

    hauteur = round(LARGEUR_LANCEMENT * 209 / 577)
    for suffixe, k in (("", 1), ("@2x", 2), ("@3x", 3)):
        ecrire(
            logo(hauteur * k, ENCRES_CLAIRES),
            xcassets / "LaunchImage.imageset" / f"LaunchImage{suffixe}.png",
        )


# --------------------------------------------------------------------------
# Web
# --------------------------------------------------------------------------
def web() -> None:
    print("Web")
    base = PROJET / "web"
    ecrire(carre(ecusson(26, ENCRES_CLAIRES), 32, fond=FOND_ICONE, rayon=0.22),
           base / "favicon.png")
    for cote in (192, 512):
        ecrire(
            carre(ecusson(round(cote * 0.62), ENCRES_CLAIRES), cote,
                  fond=FOND_ICONE, rayon=0.22),
            base / "icons" / f"Icon-{cote}.png",
        )
        # Version « maskable » : la plateforme peut rogner jusqu'aux 80 %
        # centraux, l'ecusson est donc reduit et le fond va bord a bord.
        ecrire(
            carre(ecusson(round(cote * 0.45), ENCRES_CLAIRES), cote, fond=FOND_ICONE),
            base / "icons" / f"Icon-maskable-{cote}.png",
        )


if __name__ == "__main__":
    print(f"source : {rendu.SOURCE.relative_to(PROJET)}\n")
    assets_flutter()
    android()
    ios()
    web()
    print("\nTermine.")