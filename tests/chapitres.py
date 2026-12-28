#!/usr/bin/env python3
"""Nouveaux chapitres (bin/foyer-chapitres), sans réseau : pages d'exemple aux
liens réels. Séries par titre ou par lien, dernier lu à la main, plusieurs
sources comparées par numéro, flux RSS, site quelconque, reprise des anciennes
données, aucune fausse nouveauté."""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

R = Path(__file__).resolve().parent.parent
SM = "https://www.scan-manga.com"
fautes = []


def verif(cond, msg):
    if not cond:
        fautes.append(msg)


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
    ETAT, CONF = Path(f"{h}/.local/state/foyer/chapitres.json"), Path(f"{h}/.config/foyer/chapitres.json")

    def ch(*a, echoue=False):
        p = subprocess.run([sys.executable, str(R / "bin/foyer-chapitres"), *a], env=env, capture_output=True, text=True)
        verif((p.returncode != 0) == echoue, f"foyer-chapitres {' '.join(a)} : code {p.returncode} {p.stderr.strip()[-300:]}")
        return p

    def d():
        return json.loads(ETAT.read_text())

    def sorties(cle):
        return [(x["num"], bool(x.get("ancien")), bool(x["lu"])) for x in d()["sorties"] if x["cle"] == cle]

    def notifs():
        import time
        time.sleep(0.4)
        f = Path(f"{h}/notify-send")
        n = len(f.read_text().splitlines()) if f.exists() else 0
        f.unlink(missing_ok=True)
        return n

    def page_sm(slug, nums, site=None):
        """Page de série de Scan-Manga ; site : chapitres chez l'éditeur."""
        l = "".join(f'<li><a href="{f"https://{site}/{n}" if site else f"{SM}/lecture-en-ligne/{slug}-Chapitre-{n}-FR_{900000 + n}.html"}">Chapitre {n}</a> <a href="#">Lire en ligne</a></li>' for n in nums)
        (pages / f"{slug}.html").write_text(f'<ul>{l}<li><a href="{SM}/lecture-en-ligne/{slug}-Chapitre-Extra-4-FR_259768.html">Chapitre Extra 4</a></li><a href="https://www.amazon.fr/x">Acheter ce Tome</a></ul>')

    # Sans série : l'accueil est lu, rien n'est gardé
    ch("verifier")
    verif(not d()["sorties"] and len(d()["recentes"]) == 3, "premier passage sans série")
    # Suivre une série dont l'accueil a donné la page : 3 derniers, pas annoncés
    ch("suivre", "girlfriend manual")
    G = "girlfriendmanual"
    verif(sorties(G) == [(24, True, False), (23, True, False), (22, True, False)], f"suivre : {sorties(G)}")
    # Par mots du titre, sans page : depuis l'accueil ; « Chapitres 58 à 61 » = 61
    ch("suivre", "baby feet")
    verif([x[0] for x in sorties("babyfeet")][:1] == [61], f"mots du titre : {sorties('babyfeet')}")

    # Dernier lu à la main
    ch("lu", G, "23")
    verif(sorties(G) == [(24, True, False), (23, True, True), (22, True, True)], f"lu 23 : {sorties(G)}")
    ch("lu", G, "21")
    verif(not any(x[2] for x in sorties(G)), "revenir en arrière : 22 à 24 de nouveau à lire")
    # Le suivant à lire est le 22, pas le dernier
    ch("suivant", G)
    verif(d()["series"][G]["lu"] == 22 and "596084" in Path(f"{h}/xdg-open").read_text(), "suivant : chapitre 22 attendu")
    verif(d()["historique"][0]["num"] == 22, "suivant : absent de l'historique")
    # Rouvrir un ancien chapitre ne fait pas reculer
    ch("lire", f"{G}-22")
    ch("lu", G, "24")
    ch("lire", f"{G}-22")
    verif(d()["series"][G]["lu"] == 24, "rouvrir le 22 a fait reculer le dernier lu")

    # Nouveau chapitre : une notification, une seule fois
    p = pages / "Girlfriend-Manual.html"
    p.write_text(p.read_text().replace("<ul>", f'<ul><li><a href="{SM}/lecture-en-ligne/Girlfriend-Manual-Chapitre-25-FR_597000.html">Chapitre 25</a></li>', 1))
    notifs()
    ch("verifier", "--maintenant")
    verif(d()["trouvees"] == 1 and notifs() == 1 and sorties(G)[0] == (25, False, False), f"chapitre 25 : {sorties(G)}")

    # Deuxième source, site quelconque, avec un encadré d'autres séries
    def autre(nums):
        l = "".join(f'<a href="/manga/gm/chapter-{n}/">Chapter {n}</a>' for n in nums)
        (pages / "gm").write_text(f'<h1>Girlfriend Manual</h1>{l}<a href="/manga/zz/chapter-900/">Chapter 900</a><a href="https://pub.example/chapter-999">Chapter 999</a>')
    U = "https://autre.example/manga/gm"
    autre(range(24, 0, -1))
    ch("source", G, U)
    verif(d()["trouvees"] == 1 and d()["series"][G]["max"] == 25, f"source ajoutée : {d()['series'][G]['max']}")
    autre(range(26, 0, -1))                       # le 26 sort d'abord là
    notifs()
    ch("verifier", "--maintenant")
    x = d()["sorties"][0]
    verif(d()["trouvees"] == 1 and x["num"] == 26 and x["url"] == "https://autre.example/manga/gm/chapter-26/", f"26 sur l'autre site : {x}")
    p.write_text(p.read_text().replace("<ul>", f'<ul><li><a href="{SM}/lecture-en-ligne/Girlfriend-Manual-Chapitre-26-FR_597100.html">Chapitre 26</a></li>', 1))
    ch("verifier", "--maintenant")                # puis sur Scan-Manga : déjà annoncé
    verif(d()["trouvees"] == 0 and notifs() == 1 and d()["sorties"][0]["url"] == x["url"], "26 annoncé deux fois")
    # Une source en panne ne bloque pas l'autre, et se voit
    (pages / "gm").unlink()
    ch("verifier", "--maintenant")
    verif(d()["series"][G]["sources"][U]["erreur"] and d()["series"][G]["sources"][U]["dernier"] == 26, "panne d'une source non signalée")
    ch("sans-source", G, U)

    # Flux RSS de tout un site : seulement la série
    (pages / "flux.xml").write_text('<?xml version="1.0"?><rss><channel><title>Mon site</title>'
                                    + "".join(f"<item><title>{t}</title><link>https://rss.example/{i}</link></item>" for i, t in enumerate(
                                        ["Kingdom Chapitre 899", "Autre Chapitre 5000", "Kingdom - Chapitre 898.5"])) + "</channel></rss>")
    ch("suivre", "Kingdom")
    verif("kingdom" in d()["introuvables"], "série introuvable non signalée")
    ch("source", "kingdom", "https://rss.example/flux.xml")
    verif([x[0] for x in sorties("kingdom")] == [899, 898.5] and "kingdom" not in d()["introuvables"], f"flux : {sorties('kingdom')}")
    # Page illisible : refusée, avec la raison
    (pages / "vide").write_text("<html><script>charge()</script></html>")
    verif("Aucun chapitre" in ch("source", "kingdom", "https://x.example/vide", echoue=True).stderr, "page sans liste acceptée")
    ch("source", "kingdom", "file:///etc/passwd", echoue=True)

    # Chapitres chez l'éditeur (One Piece) ; leurs liens changent : pas de fausse nouveauté
    OP = f"{SM}/391-93201/One-Piece.html"
    page_sm("One-Piece", range(1202, 1180, -1), "mangaplus.shueisha.co.jp/viewer")
    ch("suivre", OP)
    verif([x[0] for x in sorties("onepiece")] == [1202, 1201, 1200], f"One Piece : {sorties('onepiece')}")
    page_sm("One-Piece", range(1203, 1180, -1), "www.izneo.com/fr")
    ch("verifier", "--maintenant")
    verif(d()["trouvees"] == 1 and all("izneo" in x["url"] for x in d()["sorties"] if x["cle"] == "onepiece"), "liens d'éditeur changés")

    # Série de 700 chapitres relue : rien de neuf
    page_sm("Longue-Serie", range(700, 0, -1))
    ch("suivre", f"{SM}/9999/Longue-Serie.html")
    notifs()
    for _ in range(4):
        ch("verifier", "--maintenant")
    verif(notifs() == 0 and len(sorties("longueserie")) == 3, "série longue : fausses notifications")
    ch("retirer", "longueserie")
    verif("longueserie" not in d()["series"], "série retirée encore là")
    ch("tout-lu")
    verif(all(x["lu"] for x in d()["sorties"]), "tout-lu")

    # Anciennes données (séries en texte, identifiants du site) : reprises
    CONF.write_text(json.dumps({"actif": True, "carte": True, "position": "haut-gauche", "series": [f"{SM}/1/Infinite-Mage.html", "kingdom"]}))
    vieux = lambda i, s, c, lu: {"id": str(i), "serie": s, "chapitre": c, "url": f"{SM}/{i}", "vu": 1, "lu": lu}
    ETAT.write_text(json.dumps({"version": 2, "ids": ["1"], "verifie": 5, "sorties": [vieux(1, "Infinite Mage", "Chapitre 199", 9), vieux(2, "Kingdom", "Chapitre 899", 0)],
                                "historique": [vieux(3, "Infinite Mage", "Chapitre 65", 8), vieux(1, "Infinite Mage", "Chapitre 199", 9), vieux(4, "Kingdom", "Chapitre 898", 7)]}))
    page_sm("Infinite-Mage", range(200, 0, -1))
    notifs()
    ch("migrer")
    verif(d()["series"]["infinitemage"]["lu"] == 199 and d()["series"]["kingdom"]["lu"] == 898, "dernier lu non repris de l'historique")
    ch("verifier")
    verif(d()["trouvees"] == 1 and notifs() == 1, f"après reprise : seul le 200 est nouveau ({d()['trouvees']})")
    c = json.loads(CONF.read_text())
    verif(c["series"][0] == {"nom": "Infinite Mage", "sources": [f"{SM}/1/Infinite-Mage.html"]} and c["position"] == "haut-gauche", f"réglages : {c}")
    verif(not Path(f"{h}/.local/share/foyer/chapitres.json").exists(), "données écrites dans le dépôt de Foyer")

if fautes:
    print("Chapitres :\n" + "\n".join("  " + f for f in fautes))
    sys.exit(1)
print("Chapitres : numéros, dernier lu, plusieurs sources, flux, éditeur, reprise des données.")
