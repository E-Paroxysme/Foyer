#!/usr/bin/env python3
"""Couleurs tirées du fond (bin/foyer-palette) : quel que soit le fond (vert
menthe, jaune pâle, gris, rouge sombre…), le style et le mode, les paires
texte/fond restent lisibles (seuils WCAG). Sans ImageMagick : les « images »
sont des listes de pixels fabriquées ici."""
import colorsys
import importlib.machinery
import importlib.util
import sys
from pathlib import Path

R = Path(__file__).resolve().parent.parent
chargeur = importlib.machinery.SourceFileLoader("palette", str(R / "bin/foyer-palette"))
spec = importlib.util.spec_from_loader("palette", chargeur)
P = importlib.util.module_from_spec(spec)
chargeur.exec_module(P)


def degrade(h1, h2, s=0.7, v1=0.9, v2=0.3):
    """Dégradé de 96×96 pixels entre deux teintes HSV (0–1)."""
    return [colorsys.hsv_to_rgb(h1 + (h2 - h1) * i / 95, s, v1 + (v2 - v1) * j / 95)
            for i in range(96) for j in range(96)]


FONDS = {
    "menthe": degrade(0.44, 0.46, 0.8, 0.92, 0.25),
    "jaune pâle": degrade(0.15, 0.16, 0.25, 0.97, 0.85),
    "gris": degrade(0, 0, 0.0, 0.8, 0.2),
    "rouge sombre": degrade(0.0, 0.02, 0.8, 0.5, 0.1),
    "ciel": degrade(0.58, 0.62, 0.6, 1.0, 0.3),
    "violet": degrade(0.78, 0.80, 0.8, 0.9, 0.3),
    "noir": degrade(0, 0, 0.0, 0.05, 0.0),
    "blanc": degrade(0, 0, 0.0, 1.0, 0.95),
    "deux teintes": degrade(0.05, 0.6, 0.8, 0.9, 0.5),
}
SEUILS = [  # (jeton, fond, ratio minimal)
    ("texte", "panneau", 7), ("accentTexte", "panneau", 4.5), ("surAccent", "accent", 4.5),
    ("accent", "panneau", 3),
]
SEUILS_RETRO = [("encre", "module", 7), ("etiquette", "module", 4.5), ("etiquette", "coque", 4.5)]

fautes, n = [], 0
for nom, px in FONDS.items():
    P.pixels = lambda _image, px=px: px
    for style in P.STYLES:
        for mode, retro in (("sombre", False), ("clair", True)):
            pal = P.palette("x", style, mode, retro)
            c, r = pal["couleurs"], pal.get("retro", {})
            tous = {**c, **r}
            for a, b, seuil in SEUILS + (SEUILS_RETRO if retro else []):
                k = P.contraste(P.depuis_hex(tous[a]), P.depuis_hex(tous[b]))
                n += 1
                if k < seuil - 0.05:
                    fautes.append(f"{nom} / {style} / {mode} : {a} sur {b} = {k:.2f} (< {seuil})")
            if retro and "encreAfficheur" in r:
                k = P.contraste(P.depuis_hex(r["encreAfficheur"]), P.depuis_hex(r["afficheur"]))
                n += 1
                if k < 6.95:
                    fautes.append(f"{nom} / {style} : afficheur {k:.2f}")
            if pal["gtk"]["accent"] not in list(P.GTK) + ["slate"]:
                fautes.append(f"{nom} : accent GTK inconnu {pal['gtk']['accent']}")
if fautes:
    print("Contrastes insuffisants :")
    print("\n".join("  " + f for f in fautes))
    sys.exit(1)
print(f"Palette du fond : {n} contrastes vérifiés ({len(FONDS)} fonds × {len(P.STYLES)} styles × 2 modes).")
