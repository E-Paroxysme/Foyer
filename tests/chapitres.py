#!/usr/bin/env python3
"""Nouveaux chapitres (bin/foyer-chapitres), sans réseau (pages d'exemple aux
liens réels de Scan-Manga) : séries suivies par mots du titre ou par lien,
derniers chapitres d'une série qu'on commence à suivre (« anciens », pas
comptés comme nouveaux), page de série relue, lecture → historique, données
hors du dépôt de Foyer, réglages."""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

R = Path(__file__).resolve().parent.parent
fautes = []
with tempfile.TemporaryDirectory() as h:
    pages = Path(h) / "pages"
    pages.mkdir()
    shutil.copy(R / "tests/donnees/scan-manga.html", pages / "accueil.html")
    shutil.copy(R / "tests/donnees/scan-manga-serie.html", pages / "Girlfriend-Manual.html")
    os.makedirs(f"{h}/bin")
    for f in ("xdg-open", "notify-send"):
        Path(f"{h}/bin/{f}").write_text(f"#!/bin/sh\necho \"$@\" >> \"$HOME/{f}\"\n")
        os.chmod(f"{h}/bin/{f}", 0o755)
    env = dict(os.environ, HOME=h, XDG_CONFIG_HOME=f"{h}/.config", XDG_DATA_HOME=f"{h}/.local/share",
               XDG_STATE_HOME=f"{h}/.local/state", PATH=f"{h}/bin:" + os.environ["PATH"], FOYER_CHAPITRES_PAGES=str(pages))

    def ch(*a):
        p = subprocess.run([sys.executable, str(R / "bin/foyer-chapitres"), *a], env=env, capture_output=True, text=True)
        if p.returncode != 0:
            fautes.append(f"foyer-chapitres {' '.join(a)} : {p.stderr.strip()}")
        return p

    def donnees():
        return json.loads(Path(f"{h}/.local/state/foyer/chapitres.json").read_text())

    ch("verifier")
    d = donnees()
    if d["sorties"] or len(d.get("recentes", [])) != 3:
        fautes.append("premier passage : rien à garder sans série, 3 sorties lues sur l'accueil")
    if not d["pages"].get("girlfriendmanual", "").endswith("/17303/Girlfriend-Manual.html"):
        fautes.append("lien de la page d'une série non retenu depuis l'accueil")
    # Suivre une série dont on connaît la page : ses 3 derniers chapitres, en « anciens »
    ch("suivre", "girlfriend")
    s = donnees()["sorties"]
    if [x["chapitre"] for x in s] != ["Chapitre 24", "Chapitre 23", "Chapitre 22"] or not all(x.get("ancien") for x in s):
        fautes.append("suivre : 3 derniers chapitres « anciens » attendus " + repr([(x["chapitre"], x.get("ancien")) for x in s]))
    # Suivre par mots du titre, sans page connue : depuis les sorties récentes
    ch("suivre", "baby feet")
    s = donnees()["sorties"]
    if not any(x["serie"] == "Everything Is Under the Baby's Feet" and x["chapitre"] == "Chapitres 58 à 61" for x in s):
        fautes.append("suivre par mots : sortie récente non retrouvée")
    # Nouveau chapitre sur la page de la série → nouveau (pas ancien) + notification
    (pages / "Girlfriend-Manual.html").write_text((pages / "Girlfriend-Manual.html").read_text().replace(
        "<ul>", '<ul><li><a href="https://www.scan-manga.com/lecture-en-ligne/Girlfriend-Manual-Chapitre-25-FR_597000.html">Chapitre 25</a></li>'))
    ch("verifier", "--maintenant")
    d = donnees()
    neuf = [x for x in d["sorties"] if x["chapitre"] == "Chapitre 25"]
    if not neuf or neuf[0].get("ancien") or d["trouvees"] != 1:
        fautes.append("page de série relue : chapitre 25 attendu comme nouveau")
    if not Path(f"{h}/notify-send").exists():
        fautes.append("pas de notification pour le chapitre 25")
    # Lire → historique, avec son lien
    ch("lire", neuf[0]["id"] if neuf else "?")
    d = donnees()
    if not d["historique"] or d["historique"][0]["url"].split("_")[-1] != "597000.html":
        fautes.append("lire : pas dans l'historique avec son lien")
    if Path(f"{h}/.local/share/foyer/chapitres.json").exists():
        fautes.append("données écrites dans ~/.local/share/foyer (le dépôt de Foyer)")
    # Série longue (700 chapitres) relue plusieurs fois : aucun faux « nouveau »
    # (avant : liste des ids pleine de doublons, chapitres oubliés → rafale de notifications)
    longue = "".join(f'<li><a href="https://www.scan-manga.com/lecture-en-ligne/Longue-Serie-Chapitre-{n}-FR_{800000 + n}.html">Chapitre {n}</a></li>'
                     for n in range(700, 0, -1))
    (pages / "Longue-Serie.html").write_text(f"<html><body><ul>{longue}</ul></body></html>")
    ch("suivre", "https://www.scan-manga.com/9999/Longue-Serie.html")
    Path(f"{h}/notify-send").unlink(missing_ok=True)
    for _ in range(6):
        ch("verifier", "--maintenant")
    d = donnees()
    if Path(f"{h}/notify-send").exists() or d["trouvees"] != 0:
        fautes.append("série longue relue : fausses notifications")
    if len(d["ids"]) != len(set(d["ids"])):
        fautes.append("doublons dans la liste des chapitres vus")
    if sum(1 for x in d["sorties"] if "Longue" in x["url"]) != 3:
        fautes.append("série longue : 3 anciens attendus")
    # Série lisible chez l'éditeur (One Piece) : liens externes, achats ignorés
    def page_op(nums, site="mangaplus.shueisha.co.jp/viewer"):
        ext = "".join(f'<li><a href="https://{site}/{n}">Chapitre {n}</a> : titre <a href="https://{site}/{n}">Lire en ligne</a></li>' for n in nums)
        (pages / "One-Piece.html").write_text(f"""<ul>{ext}<li><a href="https://www.scan-manga.com/lecture-en-ligne/One-Piece-Chapitre-Extra-4-FR_259768.html">Chapitre Extra 4</a></li>
            <a href="https://www.amazon.fr/x">Acheter ce Tome</a></ul>""")
    op = "https://www.scan-manga.com/391-93201/One-Piece.html"
    page_op(range(1202, 1180, -1))
    ch("suivre", op)
    lus = [x for x in donnees()["sorties"] if x["serie"] == "One Piece"]
    if [x["chapitre"] for x in lus] != ["Chapitre 1202", "Chapitre 1201", "Chapitre 1200"]:
        fautes.append("chapitres chez l'éditeur : " + repr([x["chapitre"] for x in lus]))
    page_op(range(1203, 1180, -1), "www.izneo.com/fr")       # un nouveau, et tous les liens changent
    Path(f"{h}/notify-send").unlink(missing_ok=True)
    ch("verifier", "--maintenant")
    d = donnees()
    lus = [x for x in d["sorties"] if x["serie"] == "One Piece"]
    if d["trouvees"] != 1 or [x["chapitre"] for x in lus if not x.get("ancien")] != ["Chapitre 1203"]:
        fautes.append("liens d'éditeur changés : un seul nouveau (1203) attendu")
    if not all("izneo" in x["url"] for x in lus):
        fautes.append("lien d'un chapitre déplacé non mis à jour")
    # Données d'avant (seuls les extras connus) : pas de fausse nouveauté après la mise à jour
    d["version"], d["connus_series"] = 0, {op: ["259768"]}
    d["sorties"] = [x for x in d["sorties"] if x["serie"] != "One Piece"]
    d["sorties"].append({"id": "259768", "serie": "One Piece", "chapitre": "Chapitre Extra 4", "url": "https://x/", "page": op, "vu": 1, "lu": 0, "ancien": True})
    Path(f"{h}/.local/state/foyer/chapitres.json").write_text(json.dumps(d))
    ch("verifier")
    d = donnees()
    lus = [x for x in d["sorties"] if x["serie"] == "One Piece"]
    if d["trouvees"] != 0 or [x["chapitre"] for x in lus] != ["Chapitre 1203", "Chapitre 1202", "Chapitre 1201"] or not all(x.get("ancien") for x in lus):
        fautes.append("mise à jour des données : " + repr([(x["chapitre"], x.get("ancien")) for x in lus]))
    ch("retirer", op)
    # Série qu'aucune source ne peut trouver : signalée
    ch("suivre", "one piece")
    if "one piece" not in donnees()["introuvables"]:
        fautes.append("série introuvable non signalée")
    ch("retirer", "one piece")
    if donnees()["introuvables"]:
        fautes.append("série retirée encore signalée introuvable")
    ch("position", "haut-gauche")
    ch("retirer", "girlfriend")
    ch("retirer", "https://www.scan-manga.com/9999/Longue-Serie.html")
    r = json.loads(Path(f"{h}/.config/foyer/chapitres.json").read_text())
    if r["series"] != ["baby feet"] or r["position"] != "haut-gauche":
        fautes.append("réglages : " + repr(r))
if fautes:
    print("Chapitres :\n" + "\n".join("  " + f for f in fautes))
    sys.exit(1)
print("Chapitres : accueil et pages de séries, anciens et nouveaux, historique, réglages.")
