"""Reconstruction haute definition du logo TRUSTLINE.

Le fichier fourni par la marque (`logo_source.png`, 607x607) est trop petit
pour une icone 1024 : l'ecusson n'y occupe que 173x209 pixels. On ne l'agrandit
donc pas betement. Chaque encre du logo est isolee sous forme de carte de
couverture, reechantillonnee en bicubique puis **reseuillee** : le contour
redevient franc au lieu de devenir flou. Le rendu final passe par un
sursechantillonnage x4 qui fournit l'antialiasing.

Trois encres, separees par la couleur et par la zone :

* `noir`  : le contour de l'ecusson ;
* `encre` : le « T » de l'ecusson et le mot « TRUST » ;
* `vert`  : le « L » de l'ecusson et le mot « LINE ».

Les separer permet de produire la variante claire (encres sombres passees en
blanc) posee sur les fonds sombres de l'application.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

RACINE = Path(__file__).resolve().parent
SOURCE = RACINE / "logo_source.png"

# Couleurs relevees dans le PNG d'origine.
NOIR = (0, 0, 0)
ENCRE = (11, 31, 58)
VERT = (32, 199, 122)
BLANC = (255, 255, 255)

# Boites de contenu mesurees dans la source (x0, y0, x1, y1), bornes hautes
# exclues.
BOITE_ECUSSON = (25, 218, 198, 427)
BOITE_LOGO = (25, 218, 602, 427)

# Le « T » de l'ecusson, en coordonnees source : c'est la seule encre sombre
# situee a l'interieur de l'ecusson qui ne soit pas le contour.
BOITES_T = ((60, 277, 121, 289), (83, 277, 98, 347))
# Le « L » vert, qui chevauche le fut du T.
BOITES_L = ((104, 311, 117, 370), (104, 359, 146, 370))

# Facteur de sursechantillonnage du rendu.
SS = 4


def _cartes() -> dict[str, np.ndarray]:
    """Carte de couverture (0..1) de chaque encre, sur l'image source entiere."""
    src = np.asarray(Image.open(SOURCE).convert("RGB")).astype(float)
    r, g, b = src[..., 0], src[..., 1], src[..., 2]

    # Un pixel melange blanc + vert garde un ecart vert/rouge marque ; un
    # melange blanc + encre non. Le seuil separe les deux familles bien avant
    # la demi-couverture, seule zone qui compte apres seuillage.
    est_vert = (g - r > 45) & (g - b > 25)

    couverture_vert = np.clip((255.0 - r) / (255.0 - VERT[0]), 0, 1)
    couverture_sombre = np.clip((255.0 - r) / 250.0, 0, 1)

    vert = np.where(est_vert, couverture_vert, 0.0)
    sombre = np.where(est_vert, 0.0, couverture_sombre)

    # Le « T » et le « L » de l'ecusson sont redessines exactement par `_rendre` :
    # on efface ici leur couverture, franges d'antialiasing comprises, pour
    # qu'aucun liseré ne depasse du rectangle net.
    for x0, y0, x1, y1 in BOITES_T + BOITES_L:
        sombre[y0 - 2 : y1 + 2, x0 - 2 : x1 + 2] = 0.0
        vert[y0 - 2 : y1 + 2, x0 - 2 : x1 + 2] = 0.0

    # Repartition des encres sombres : contour de l'ecusson d'un cote, mot
    # TRUSTLINE de l'autre.
    mot = np.zeros(sombre.shape, dtype=bool)
    mot[:, BOITE_ECUSSON[2] :] = True

    return {
        "noir": np.where(mot, 0.0, sombre),
        "encre": np.where(mot, sombre, 0.0),
        "vert": vert,
    }


_CARTES = _cartes()


def _masque(carte: np.ndarray, boite, taille) -> Image.Image:
    """Agrandit une carte de couverture puis la reseuille."""
    x0, y0, x1, y1 = boite
    decoupe = (carte[y0:y1, x0:x1] * 255).astype(np.uint8)
    grand = Image.fromarray(decoupe, "L").resize(taille, Image.BICUBIC)
    return Image.fromarray(
        np.where(np.asarray(grand) >= 128, 255, 0).astype(np.uint8), "L"
    )


def _rendre(boite, hauteur: int, encres: dict[str, tuple]) -> Image.Image:
    """Rend une decoupe du logo a la hauteur demandee, fond transparent."""
    x0, y0, x1, y1 = boite
    largeur = round(hauteur * (x1 - x0) / (y1 - y0))
    grand = (largeur * SS, hauteur * SS)

    calque = Image.new("RGBA", grand, (0, 0, 0, 0))
    for nom in ("noir", "encre", "vert"):
        couleur = encres.get(nom)
        if couleur is None:
            continue
        calque.paste(
            Image.new("RGBA", grand, couleur + (255,)),
            (0, 0),
            _masque(_CARTES[nom], boite, grand),
        )

    # Le « T » et le « L » de l'ecusson sont de purs rectangles : les redessiner
    # exactement evite les angles ebreches que laisse le reseuillage.
    dessin = ImageDraw.Draw(calque)
    k = grand[0] / (x1 - x0)
    for boites, nom in ((BOITES_T, "encre"), (BOITES_L, "vert")):
        couleur = encres.get(nom)
        if couleur is None:
            continue
        for bx0, by0, bx1, by1 in boites:
            dessin.rectangle(
                [
                    round((bx0 - x0) * k),
                    round((by0 - y0) * k),
                    round((bx1 - x0) * k) - 1,
                    round((by1 - y0) * k) - 1,
                ],
                fill=couleur + (255,),
            )

    # La reduction par moyenne de zone fait l'antialiasing.
    return calque.resize((largeur, hauteur), Image.BOX)


ENCRES_ORIGINE = {"noir": NOIR, "encre": ENCRE, "vert": VERT}
ENCRES_CLAIRES = {"noir": BLANC, "encre": BLANC, "vert": VERT}
ENCRES_PLEINES = {"noir": BLANC, "encre": BLANC, "vert": BLANC}


def ecusson(hauteur: int, encres=ENCRES_ORIGINE) -> Image.Image:
    """L'ecusson seul (plus haut que large), fond transparent."""
    return _rendre(BOITE_ECUSSON, hauteur, encres)


def logo(hauteur: int, encres=ENCRES_ORIGINE) -> Image.Image:
    """Le verrou complet : ecusson + TRUSTLINE + signature."""
    return _rendre(BOITE_LOGO, hauteur, encres)


def carre(image: Image.Image, cote: int, fond=None, rayon: float = 0.0) -> Image.Image:
    """Centre une image dans un carre, avec fond plein ou degrade optionnel."""
    if fond is None:
        toile = Image.new("RGBA", (cote, cote), (0, 0, 0, 0))
    elif isinstance(fond, tuple) and len(fond) == 2:
        haut, bas = fond
        rampe = np.linspace(0, 1, cote)[:, None]
        pixels = np.stack(
            [np.full((cote, cote), h * (1 - rampe) + b * rampe) for h, b in zip(haut, bas)]
            + [np.full((cote, cote), 255.0)],
            axis=2,
        )
        toile = Image.fromarray(pixels.astype(np.uint8), "RGBA")
    else:
        toile = Image.new("RGBA", (cote, cote), fond + (255,))

    if rayon:
        from PIL import ImageDraw

        ss = 4
        forme = Image.new("L", (cote * ss, cote * ss), 0)
        ImageDraw.Draw(forme).rounded_rectangle(
            [0, 0, cote * ss - 1, cote * ss - 1], radius=rayon * cote * ss, fill=255
        )
        toile.putalpha(forme.resize((cote, cote), Image.BOX))

    toile.alpha_composite(
        image, ((cote - image.width) // 2, (cote - image.height) // 2)
    )
    return toile