#!/usr/bin/env python3
"""Chaque fichier de Foyer qu'un module lit doit faire partie de son empreinte
(bin/foyer, empreinte_module) : sinon « foyer update » sauterait le module alors
que ce fichier a changé. Ce test liste les oublis. Lancer : python3 tests/empreintes.py"""
import re
import sys
from pathlib import Path

R = Path(__file__).resolve().parent.parent
foyer = (R / "bin/foyer").read_text()
bloc = foyer[foyer.index("empreinte_module() {"):]
bloc = bloc[:bloc.index("\n}\n")]
toujours = re.search(r'TOUJOURS=" ([^"]*) "', foyer).group(1).split()

# module → chemins couverts (cas « a|b) … ;; » de empreinte_module)
couverts = {}
for m in re.finditer(r"^\s{6}([\w|-]+)\)(.*?);;", bloc, re.S | re.M):
    chemins = re.findall(r'\$FOYER_DIR/([\w./-]+)', m.group(2))
    for nom in m.group(1).split("|"):
        couverts.setdefault(nom, []).extend(chemins)

oublis = []
for f in sorted((R / "modules").glob("[0-9][0-9]-*.sh")):
    nom = f.stem.split("-", 1)[1]
    if nom in toujours:
        continue
    lus = set(re.findall(r'\$FOYER_DIR/([\w./-]+)', f.read_text()))
    lus -= {"modules/commun.sh", f"modules/{f.name}"}
    for chemin in sorted(lus):
        chemin = chemin.rstrip("/")
        if not any(chemin == c.rstrip("/") or chemin.startswith(c.rstrip("/") + "/") for c in couverts.get(nom, [])):
            oublis.append(f"{f.name} lit $FOYER_DIR/{chemin}, absent de son empreinte (bin/foyer, empreinte_module, cas « {nom} »)")

for o in oublis:
    print("ÉCHEC", o)
print(f"{'ok' if not oublis else str(len(oublis)) + ' oubli(s)'} : empreintes des modules")
sys.exit(1 if oublis else 0)
