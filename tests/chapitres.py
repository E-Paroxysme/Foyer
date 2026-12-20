#!/usr/bin/env python3
"""Nouveaux chapitres (bin/foyer-chapitres), sans réseau : lecture d'une page
d'exemple (liens réels de Scan-Manga), séries suivies (mots dans le titre),
premier passage silencieux, lecture → historique, retrait d'une série."""
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

R = Path(__file__).resolve().parent.parent
PAGE = R / "tests/donnees/scan-manga.html"
fautes = []
with tempfile.TemporaryDirectory() as h:
    os.makedirs(f"{h}/bin")
    Path(f"{h}/bin/xdg-open").write_text("#!/bin/sh\necho \"$@\" >> \"$HOME/ouvert\"\n")
    Path(f"{h}/bin/notify-send").write_text("#!/bin/sh\necho \"$@\" >> \"$HOME/notifs\"\n")
    for f in ("xdg-open", "notify-send"):
        os.chmod(f"{h}/bin/{f}", 0o755)
    env = dict(os.environ, HOME=h, XDG_CONFIG_HOME=f"{h}/.config", XDG_DATA_HOME=f"{h}/.local/share",
               PATH=f"{h}/bin:" + os.environ["PATH"])

    def ch(*a):
        p = subprocess.run([sys.executable, str(R / "bin/foyer-chapitres"), *a], env=env, capture_output=True, text=True)
        if p.returncode != 0:
            fautes.append(f"foyer-chapitres {' '.join(a)} : {p.stderr.strip()}")
        return p

    def donnees():
        return json.loads(Path(f"{h}/.local/share/foyer/chapitres.json").read_text())

    ch("verifier", "--fichier", str(PAGE))
    if donnees()["sorties"]:
        fautes.append("sans série suivie, des sorties ont été gardées")
    if len(donnees().get("recentes", [])) != 3:
        fautes.append("page d'exemple : 3 sorties attendues, %d lues" % len(donnees().get("recentes", [])))
    ch("suivre", "baby feet")            # mots du titre, dans le désordre de la ponctuation
    s = donnees()["sorties"]
    if [x["serie"] for x in s] != ["Everything Is Under the Baby's Feet"] or s[0]["chapitre"] != "Chapitres 58 à 61":
        fautes.append("suivre : sortie récente non retrouvée " + repr([(x["serie"], x["chapitre"]) for x in s]))
    ch("lire", s[0]["id"])
    d = donnees()
    if not d["sorties"][0]["lu"] or len(d["historique"]) != 1:
        fautes.append("lire : pas marqué lu ou pas dans l'historique")
    if not Path(f"{h}/ouvert").exists():
        fautes.append("lire : le chapitre ne s'ouvre pas")
    if Path(f"{h}/notifs").exists():
        fautes.append("premier passage : notification envoyée")
    ch("position", "haut-gauche")
    ch("retirer", "baby feet")
    r = json.loads(Path(f"{h}/.config/foyer/chapitres.json").read_text())
    if r["series"] or r["position"] != "haut-gauche":
        fautes.append("réglages : " + repr(r))
if fautes:
    print("Chapitres :\n" + "\n".join("  " + f for f in fautes))
    sys.exit(1)
print("Chapitres : page lue, séries suivies, lecture et historique, réglages.")
