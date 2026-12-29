#!/usr/bin/env python3
"""Bibelots perso (bin/foyer-bibelots) : création, rechargement, partage. Un
bibelot installé n'exécute rien tant qu'il n'est pas autorisé."""
import json
import os
import subprocess
import sys
import tempfile
import zipfile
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
    # Exporter puis importer : même contenu, sous-dossiers compris, à autoriser
    tel = Path(h) / "Recus"
    Path(f"{h}/.config/user-dirs.dirs").write_text('XDG_DOWNLOAD_DIR="$HOME/Recus"\n')
    d = Path(bib("nouveau", "Avec image", "qml"))
    (d / "images").mkdir()
    (d / "images/a.svg").write_text("<svg/>")
    (d / ".secret").write_text("x")
    (d / "lien.txt").symlink_to("/etc/hostname")
    z = Path(bib("exporter", "avec-image"))
    verif(z == tel / "avec-image.bibelot.zip" and sorted(zipfile.ZipFile(z).namelist())
          == ["avec-image/Bibelot.qml", "avec-image/bibelot.json", "avec-image/images/a.svg"], f"contenu exporté : {zipfile.ZipFile(z).namelist()}")
    verif(json.loads(bib("trouves")) == [], "mon propre bibelot proposé à l'import")
    bib("installer", str(z), echoue=True)         # n'écrase pas celui que j'ai créé
    bib("supprimer", "avec-image")
    (tel / "photos.zip").write_bytes(b"PK rien")
    t = json.loads(bib("trouves"))
    verif(len(t) == 1 and t[0]["fichier"] == str(z) and t[0]["code"] and not t[0]["deja"], f"trouves : {t}")
    bib("installer", "file://" + str(z))
    b = cat()["avec-image"]
    verif(b["installe"] and not b["autorise"] and not b["source"], "importé et déjà actif")
    bib("autoriser", "avec-image")
    verif((Path(cat()["avec-image"]["source"]).parent / "images/a.svg").is_file(), "image du sous-dossier non copiée")
    bib("installer", str(z))
    verif(not cat()["avec-image"]["autorise"], "nouvelle version autorisée d'office")
    # Archives piégées ou inutiles
    def zip_(nom, **f):
        with zipfile.ZipFile(tel / nom, "w", zipfile.ZIP_DEFLATED) as a:
            for k, v in f.items():
                a.writestr(k, v)
        return str(tel / nom)
    J = json.dumps({"nom": "Piège"})
    bib("installer", zip_("p1.zip", **{"bibelot.json": J, "../../evade.txt": "x"}), echoue=True)
    verif(not list(Path(h).rglob("evade.txt")), "le .zip a écrit hors du dossier")
    bib("installer", zip_("p2.zip", **{"bibelot.json": J, "gros": b"0" * (31 * 1024 * 1024)}), echoue=True)
    bib("installer", zip_("p3.zip", **{"lisezmoi.txt": "rien"}), echoue=True)
    with zipfile.ZipFile(tel / "p4.zip", "w") as a:
        a.writestr("bibelot.json", J)
        e = zipfile.ZipInfo("lien")
        e.external_attr = 0o120777 << 16
        a.writestr(e, "/etc/passwd")
    bib("installer", str(tel / "p4.zip"), echoue=True)
    verif("piege" not in cat() and not Path(f"{h}/.config/foyer/bibelots/.installation").exists(), "reste d'une archive refusée")
    # À la racine du .zip, avec un .autorise glissé dedans
    bib("installer", zip_("p5.zip", **{"bibelot.json": json.dumps({"nom": "Racine", "commande": "echo 1"}), ".autorise": ""}))
    verif(not cat()["racine"]["autorise"], ".autorise fourni dans le .zip pris en compte")
    bib("supprimer", "../../..", echoue=True)
    bib("installer", h + "/bin-absent", echoue=True)

if fautes:
    print("Bibelots :\n" + "\n".join("  " + f for f in fautes))
    sys.exit(1)
print("Bibelots perso : modèles, rechargement, import et export en .zip, rien d'exécuté sans autorisation.")
