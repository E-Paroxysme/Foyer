#!/usr/bin/env python3
"""« Ranger le bureau » avec de vrais gestes de souris, sur le banc d'essai :
déplacer, viser une place occupée, retirer dans la barre, reposer d'un clic,
agrandir, puis Terminé (enregistré) ou Annuler (rien d'écrit)."""
import json
import os
import re
import subprocess
import sys
from pathlib import Path

R = Path(__file__).resolve().parent.parent
fautes = []


def banc(*scenario):
    env = dict(os.environ, ECRAN="1920x1080", BIBELOTS="1", QT_QPA_PLATFORM="offscreen")
    p = subprocess.run([sys.executable, str(R / "tests/banc/banc.py"), "atelier", "attente:800", "bprop:ranger=true", "attente:1200", *scenario],
                       env=env, capture_output=True, text=True)
    if p.returncode:
        fautes.append("erreurs QML :\n" + "\n".join(l for l in p.stdout.splitlines() if "AVERT" in l)[-1500:])
    m = re.findall(r"ECRIT \S*/\.config/foyer/bibelots\.json (\{.*?\n?\})\s*(?=\n(?:qml|LIRE|EXEC|PROCESS|ERREURS|capture|AVERT)|\Z)", p.stdout, re.S)
    return {q["id"]: (q["x"], q["y"], q["l"], q["h"]) for q in json.loads(m[-1])["places"]} if m else None


W = "RangerBureau"
p = banc(f"souris:{W}/250,150/506,704",       # piles : 6 cases à droite, 13 en bas
         f"souris:{W}/240,430/470,430",       # vacances sur disque : occupé
         f"souris:{W}/1600,215/900,1030",     # horloge : dans la barre
         f"cap:{W}=rangement",
         f"souris:{W}/170,1035",              # et d'un clic, à la première place libre
         f"souris:{W}/1278,370", f"souris:{W}/1424,257/1509,257",   # chapitres : deux cases plus large
         f"souris:{W}/1853,34")
if not p:
    fautes.append("Terminé n'a rien enregistré")
else:
    for cle, attendu in {"piles": (6, 13, 6, 5), "vacances": (0, 6, 4, 3), "horloge": (0, 0, 6, 4), "chapitres": (23, 0, 9, 7), "carnet": (15, 0, 6, 5)}.items():
        if p.get(cle) != attendu:
            fautes.append(f"{cle} : {p.get(cle)} au lieu de {attendu}")
if banc(f"souris:{W}/250,150/506,704", f"souris:{W}/1763,34") is not None:
    fautes.append("Annuler a enregistré")
if fautes:
    print("Bureau :\n" + "\n".join("  " + f for f in fautes))
    sys.exit(1)
print("Bureau : déplacer, place occupée, retirer, reposer, agrandir, terminer, annuler.")
