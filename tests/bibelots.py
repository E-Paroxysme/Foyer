#!/usr/bin/env python3
"""Bibelots perso (bin/foyer-bibelots) : création, rechargement, partage. Un
bibelot installé n'exécute rien tant qu'il n'est pas autorisé."""
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

R = Path(__file__).resolve().parent.parent
fautes = []


def verif(cond, msg):
    if not cond:
        fautes.append(msg)


with tempfile.TemporaryDirectory() as h:
    env = dict(os.environ, HOME=h, XDG_CONFIG_HOME=f"{h}/.config", XDG_STATE_HOME=f"{h}/.local/state")

    def bib(*a, echoue=False):
        p = subprocess.run([sys.executable, str(R / "bin/foyer-bibelots"), *a], env=env, capture_output=True, text=True)
        verif((p.returncode != 0) == echoue, f"foyer-bibelots {' '.join(a)} : code {p.returncode} {p.stderr.strip()[-200:]}")
        return p.stdout.strip()

    def cat():
        return {b["id"]: b for b in json.loads(Path(f"{h}/.local/state/foyer/bibelots.json").read_text())["bibelots"]}

    # Chaque modèle fonctionne tel quel : sa commande sort quelque chose
    for genre in ("valeur", "afficheur", "liste", "jauge"):
        bib("nouveau", "Essai " + genre, genre)
        b = cat()["essai-" + genre]
        verif(b["affichage"] == genre and b["commande"], f"modèle {genre}")
        if genre != "liste":
            p = subprocess.run(["sh", "-c", b["commande"]], capture_output=True, text=True)
            verif(p.stdout.strip(), f"commande du modèle {genre} muette : {p.stderr}")
    bib("nouveau", "Essai valeur", echoue=True)
    # Nom d'un bibelot de Foyer : ne le remplace pas
    d = bib("nouveau", "Piles")
    verif(d.endswith("/piles-perso"), "nom réservé : " + d)
    # QML : copié à côté des types de Foyer ; modifié → nouveau chemin
    d = Path(bib("nouveau", "Mon Compteur", "qml"))
    s1 = cat()["mon-compteur"]["source"]
    verif(Path(s1).is_file() and 'import "../.."' in Path(s1).read_text(), "Bibelot.qml non copié")
    bib("recharger")
    verif(cat()["mon-compteur"]["source"] == s1, "rechargé sans changement")
    (d / "Bibelot.qml").write_text((d / "Bibelot.qml").read_text() + "\n")
    bib("recharger")
    verif(cat()["mon-compteur"]["source"] != s1, "modification non prise en compte")
    # JSON cassé : signalé, les autres restent
    (d / "bibelot.json").write_text("{")
    bib("recharger")
    verif(cat()["mon-compteur"].get("erreur") and "essai-jauge" in cat(), "bibelot.json cassé")
    # Partagé : sans son code tant qu'il n'est pas autorisé, même s'il prétend l'être
    p = Path(h) / "partage"
    p.mkdir()
    (p / "bibelot.json").write_text(json.dumps({"nom": "Partagé", "commande": "echo 1", "clic": "https://x.fr"}))
    (p / "Bibelot.qml").write_text("import QtQuick\nItem {}\n")
    (p / ".autorise").write_text("")
    bib("installer", str(p))
    b = cat()["partage"]
    verif(b["code"] and not b["autorise"] and not b["commande"] and not b["clic"] and not b["source"], f"code d'un bibelot installé actif : {b}")
    bib("autoriser", "partage")
    b = cat()["partage"]
    verif(b["commande"] == "echo 1" and Path(b["source"]).is_file(), "autorisation sans effet")
    bib("supprimer", "partage")
    verif("partage" not in cat(), "suppression")
    bib("supprimer", "../../..", echoue=True)
    bib("installer", h + "/bin-absent", echoue=True)

if fautes:
    print("Bibelots :\n" + "\n".join("  " + f for f in fautes))
    sys.exit(1)
print("Bibelots perso : modèles, rechargement, partage sans code non autorisé.")
