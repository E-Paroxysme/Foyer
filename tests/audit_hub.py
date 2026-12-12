#!/usr/bin/env python3
"""Audit des modules du hub réduits : chaque module en petit, normal et grand,
seul sur sa rangée puis à trois par rangée (le plus étroit). Échoue si un texte
sort de sa carte, si un élément est écrasé ou si une icône sort du cadre.
Les textes coupés proprement par « … » (titres longs) sont tolérés.
Usage : tests/audit_hub.py [thème…]   (par défaut : atelier braise)"""
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ICI = Path(__file__).resolve().parent
BANC = ICI / "banc" / "banc.py"
MODULES = ["entete", "recherche", "touches", "cassette", "instruments", "bas", "bureaux",
           "fenetres", "calendrier", "meteo", "radio", "disque", "notes", "mixeur", "rapides"]
GRAVES = {"déborde", "écrasé", "icône écrasée", "icône hors cadre"}


def dispositions():
    for h in (0, 1, 2):
        for mode in ("seul", "tiers"):
            if mode == "seul":
                rangees = [[m] for m in MODULES]
            else:
                autres = [m for m in MODULES if m != "recherche"]
                rangees = [["recherche"]] + [autres[i:i + 3] for i in range(0, len(autres), 3)]
            yield f"{h}-{mode}", {
                "rangees": rangees, "tiroir": [], "position": "large" if mode == "seul" else "centre",
                "tailles": {m: {"h": h, "l": 1} for m in MODULES},
                "widgets": {"musique": True, "fenetres": True, "instruments": True}}


def auditer(theme):
    problemes = []
    with tempfile.TemporaryDirectory() as tmp:
        for nom, d in dispositions():
            f = Path(tmp) / f"{nom}.json"
            f.write_text(json.dumps(d))
            env = dict(os.environ, DISPOSITION=str(f), QT_QPA_PLATFORM=os.environ.get("QT_QPA_PLATFORM", "offscreen"))
            out = subprocess.run([sys.executable, str(BANC), theme, "audit", f"cap:hub=audit-{theme}-{nom}"],
                                 env=env, capture_output=True, text=True, timeout=120).stdout
            ligne = next((l for l in out.splitlines() if l.startswith("AUDIT ")), None)
            if ligne is None:
                problemes.append(f"{theme} {nom} : pas de résultat (le banc a-t-il planté ?)")
                continue
            for cle, r in json.loads(ligne[6:]).items():
                for pb in r["pb"]:
                    if pb[0] in GRAVES:
                        problemes.append(f"{theme} {nom} {cle} ({r['l']} px) : {pb}")
    return problemes


def main():
    themes = sys.argv[1:] or ["atelier", "braise"]
    problemes = [p for t in themes for p in auditer(t)]
    for p in problemes:
        print(p)
    print("audit du hub :", "OK" if not problemes else f"{len(problemes)} problème(s)")
    sys.exit(1 if problemes else 0)


if __name__ == "__main__":
    main()
