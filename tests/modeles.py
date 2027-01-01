#!/usr/bin/env python3
"""Chaque repère @@cle@@ des modèles (defaults/modeles) existe pour chaque thème :
sinon l'application concernée reçoit une valeur vide (couleur manquante)."""
import json
import re
import sys
from pathlib import Path

R = Path(__file__).resolve().parent.parent
# Clés ajoutées par modules/45-theme.sh (pas dans les thèmes)
DU_MODULE = {"fenetres.decorationsTerminal", "gtk.schema", "gtk.theme", "icones.theme", "nvim.fond", "eco.barres", "eco.images",
             "verrou.nom", "verrou.image", "verrou.consigne", "langue.locale"}
DERIVEES = {"terminal.r1", "terminal.r2", "terminal.r3", "terminal.b7", "couleurs.accentTexte"}   # tirées des rôles si absentes


def fusion(a, b):
    r = dict(a)
    for k, v in b.items():
        r[k] = fusion(r[k], v) if isinstance(v, dict) and isinstance(r.get(k), dict) else v
    return r


def chemins(d, prefixe=""):
    for k, v in d.items():
        if isinstance(v, dict):
            yield from chemins(v, prefixe + k + ".")
        else:
            yield prefixe + k


defaut = json.loads((R / "defaults/foyer/theme.json").read_text())
cles = set()
for m in (R / "defaults/modeles").iterdir():
    for c in re.findall(r"@@([^@]+)@@", m.read_text()):
        cles.add((m.name, re.sub(r"\.(nu|rgb)$", "", c)))
fautes = []
for t in sorted((R / "defaults/themes").glob("*.json")):
    dispo = set(chemins(fusion(defaut, json.loads(t.read_text())))) | DU_MODULE | DERIVEES
    fautes += [f"{t.stem} : {m} demande @@{c}@@, absent" for m, c in sorted(cles) if c not in dispo]
if fautes:
    print("\n".join(fautes))
    sys.exit(1)
print(f"Modèles : {len(cles)} repères, tous définis pour les {len(list((R / 'defaults/themes').glob('*.json')))} thèmes.")
