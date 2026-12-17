#!/usr/bin/env python3
"""Ambiances (bin/foyer-ambiance) dans un dossier personnel jetable : celles de
Foyer sont valides ; appliquer pose le thème, la disposition, le code ; une
ambiance installée s'applique SANS son code tant qu'il n'est pas autorisé ;
enregistrer garde le bureau actuel."""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

R = Path(__file__).resolve().parent.parent
OUTIL = R / "bin/foyer-ambiance"
fautes = []


def verif(cond, msg):
    if not cond:
        fautes.append(msg)


# Ambiances de Foyer : JSON lisible, nom, thème connu, éléments QML présents si annoncés
for d in sorted((R / "defaults/ambiances").iterdir()):
    try:
        a = json.loads((d / "ambiance.json").read_text())
    except (OSError, ValueError) as e:
        fautes.append(f"{d.name} : ambiance.json illisible ({e})")
        continue
    verif(a.get("nom") and a.get("nom_en"), f"{d.name} : nom ou nom_en manquant")
    base = a.get("theme", {}).get("base", "braise")
    verif((R / f"defaults/themes/{base}.json").exists(), f"{d.name} : thème inconnu {base}")
    for q in (d / "elements").glob("*.qml") if (d / "elements").is_dir() else []:
        verif('import "../.."' in q.read_text(), f"{d.name}/{q.name} : doit importer \"../..\" (types de Foyer)")

with tempfile.TemporaryDirectory() as h:
    env = dict(os.environ, HOME=h, XDG_CONFIG_HOME=f"{h}/.config", XDG_STATE_HOME=f"{h}/.local/state",
               XDG_CACHE_HOME=f"{h}/.cache", FOYER_AMBIANCE_ESSAI="1")
    os.makedirs(f"{h}/.config/foyer")

    def run(*args):
        p = subprocess.run([sys.executable, str(OUTIL), *args], env=env, capture_output=True, text=True)
        if p.returncode != 0:
            fautes.append(f"foyer-ambiance {' '.join(args)} : {p.stderr.strip()}")
        return p.stdout

    liste = json.loads(run("liste"))
    verif({"braise", "atelier", "barre-du-haut"} <= {x["id"] for x in liste}, "ambiances de Foyer absentes de la liste")
    run("appliquer", "barre-du-haut")
    actif = json.loads(Path(f"{h}/.local/state/foyer/ambiance/actif.json").read_text())
    verif(len(actif["elements"]) == 1 and Path(actif["elements"][0]).is_file(), "éléments de l'ambiance non copiés")
    verif(Path(f"{h}/.local/state/foyer/ambiance/hyprland.lua").is_file(), "hyprland.lua de l'ambiance non copié")
    verif(json.loads(Path(f"{h}/.config/foyer/theme.json").read_text()).get("base") == "ocean", "thème de l'ambiance non posé")
    verif(Path(f"{h}/.config/foyer/ambiances/mon-bureau/ambiance.json").is_file(), "bureau d'avant non gardé")
    # Ambiance installée : sans son code tant qu'elle n'est pas autorisée
    src = Path(h) / "partagee"
    shutil.copytree(R / "defaults/ambiances/barre-du-haut", src)
    (src / "ambiance.json").write_text(json.dumps({"nom": "Partagée", "theme": {"base": "foret"}}))
    (src / "modeles").mkdir()
    (src / "modeles" / "cibles.json").write_text('{"a.tpl": "~/.config/essai/a.conf"}')
    (src / "modeles" / "a.tpl").write_text("@@couleurs.accent@@")
    i = json.loads(run("installer", str(src)))["id"]
    run("appliquer", i)
    actif = json.loads(Path(f"{h}/.local/state/foyer/ambiance/actif.json").read_text())
    verif(actif["elements"] == [] and not Path(f"{h}/.local/state/foyer/ambiance/hyprland.lua").exists(),
          "le code d'une ambiance installée s'exécute sans autorisation")
    verif(not Path(f"{h}/.local/state/foyer/ambiance/modeles").exists(), "modèles d'une ambiance installée pris sans autorisation")
    run("autoriser", i)
    actif = json.loads(Path(f"{h}/.local/state/foyer/ambiance/actif.json").read_text())
    verif(len(actif["elements"]) == 1, "autoriser n'active pas le code")
    verif(Path(f"{h}/.local/state/foyer/ambiance/modeles/cibles.json").is_file(), "autoriser n'active pas les modèles")
    # Enregistrer : le code actif est gardé
    run("enregistrer", "Mon été")
    verif(Path(f"{h}/.config/foyer/ambiances/mon-ete/elements/BarreHaut.qml").is_file(), "enregistrer perd les éléments")

if fautes:
    print("Ambiances :\n" + "\n".join("  " + f for f in fautes))
    sys.exit(1)
print("Ambiances : celles de Foyer valides ; appliquer, installer (code bloqué), autoriser, enregistrer.")
