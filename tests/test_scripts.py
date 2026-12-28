#!/usr/bin/env python3
"""Tests des scripts Python de Foyer (bin/) : épingler, news d'Arch, veille
mémoire, disposition du hub. Chaque test tourne dans un dossier personnel
temporaire. Lancer : python3 -m unittest tests/test_scripts.py"""
import io
import json
import os
import subprocess
import sys
import tempfile
import unittest
import urllib.request
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
BIN = RACINE / "bin"

# Les scripts testés envoient des notifications (fin de tâche, mémoire pleine…) :
# pendant les tests, notify-send ne fait rien, pour ne pas en couvrir le bureau
# de qui lance les tests sur sa machine.
MUETS = Path(tempfile.mkdtemp(prefix="foyer-tests-muets-"))
for _outil in ("notify-send",):
    (MUETS / _outil).write_text("#!/bin/sh\nexit 0\n")
    (MUETS / _outil).chmod(0o755)
os.environ["PATH"] = f"{MUETS}:{os.environ.get('PATH', '/usr/bin:/bin')}"


def charger(nom):
    """Charge un script de bin/ comme un module (sans lancer main)."""
    g = {"__name__": "test", "__file__": str(BIN / nom)}
    exec(compile((BIN / nom).read_text(), nom, "exec"), g)
    return g


class DossierPerso(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = Path(self.tmp.name)
        (self.home / ".config/foyer").mkdir(parents=True)
        self.env = dict(os.environ, HOME=str(self.home), XDG_STATE_HOME=str(self.home / ".local/state"),
                        XDG_CONFIG_HOME=str(self.home / ".config"), PATH=f"{MUETS}:/usr/bin:/bin")

    def tearDown(self):
        self.tmp.cleanup()

    def lancer(self, *args):
        return subprocess.run([sys.executable, *map(str, args)], env=self.env, capture_output=True, text=True)


class Epingler(DossierPerso):
    def setUp(self):
        super().setUp()
        (self.home / ".config/foyer/tuiles.json").write_text((RACINE / "defaults/foyer/tuiles.json").read_text())

    def tuiles(self):
        return json.loads((self.home / ".config/foyer/tuiles.json").read_text())["tuiles"]

    def test_site_dossier_commande(self):
        self.lancer(BIN / "foyer-epingler", "site", "fr.wikipedia.org")
        self.lancer(BIN / "foyer-epingler", "chemin", self.home)
        self.lancer(BIN / "foyer-epingler", "auto", "foot -e htop")
        types = [t["action"]["type"] for t in self.tuiles()[-3:]]
        self.assertEqual(types, ["url", "dossier", "commande"])
        self.assertTrue(self.tuiles()[-3]["action"]["cible"].startswith("https://"))

    def test_pas_de_doublon(self):
        self.lancer(BIN / "foyer-epingler", "site", "ent.fr")
        n = len(self.tuiles())
        r = self.lancer(BIN / "foyer-epingler", "site", "ent.fr")
        self.assertEqual(len(self.tuiles()), n)
        self.assertIn("déjà", r.stdout)

    def test_ordre_et_retrait_par_identifiant(self):
        self.lancer(BIN / "foyer-epingler", "ordre", "terminal,maj")
        ids = [t["id"] for t in self.tuiles()]
        self.assertEqual(ids[:2], ["terminal", "maj"])
        self.assertEqual(sorted(ids), sorted(t["id"] for t in json.loads((RACINE / "defaults/foyer/tuiles.json").read_text())["tuiles"]))
        self.lancer(BIN / "foyer-epingler", "retirer", "maj")
        self.assertNotIn("maj", [t["id"] for t in self.tuiles()])

    def test_ordre_invalide_refuse(self):
        avant = self.tuiles()
        r = self.lancer(BIN / "foyer-epingler", "ordre", "0,0,1")
        self.assertNotEqual(r.returncode, 0)
        self.assertEqual(self.tuiles(), avant)


FLUX = """<?xml version="1.0"?><rss version="2.0"><channel>
<item><title>Pilote NVIDIA : intervention manuelle</title><link>https://archlinux.org/news/a/</link>
<description>&lt;p&gt;Manual intervention is required before upgrading.&lt;/p&gt;</description><pubDate>{d1}</pubDate></item>
<item><title>Nouvelle version de quelque chose</title><link>https://archlinux.org/news/b/</link>
<description>Rien à faire.</description><pubDate>{d2}</pubDate></item>
</channel></rss>"""


class Nouvelles(DossierPerso):
    def executer(self, flux, *args):
        os.environ["XDG_STATE_HOME"] = str(self.home / ".local/state")
        g = charger("foyer-nouvelles")
        g["ETAT"] = self.home / ".local/state/foyer/nouvelles.json"

        class R(io.BytesIO):
            def __enter__(s): return s
            def __exit__(s, *a): pass
        ancien = urllib.request.urlopen
        urllib.request.urlopen = (lambda *a, **k: R(flux.encode())) if flux is not None else \
            (lambda *a, **k: (_ for _ in ()).throw(OSError("pas de réseau")))
        sys.argv = ["foyer-nouvelles", *args]
        sortie = io.StringIO()
        ancien_stdout, sys.stdout = sys.stdout, sortie
        try:
            return g["main"](), sortie.getvalue()
        finally:
            sys.stdout = ancien_stdout
            urllib.request.urlopen = ancien

    def dates(self, j1, j2):
        from datetime import datetime, timedelta, timezone
        from email.utils import format_datetime
        n = datetime.now(timezone.utc)
        return format_datetime(n - timedelta(days=j1)), format_datetime(n - timedelta(days=j2))

    def test_intervention_manuelle_code_11_puis_lu(self):
        d1, d2 = self.dates(2, 3)
        code, texte = self.executer(FLUX.format(d1=d1, d2=d2), "verifier")
        self.assertEqual(code, 11)
        self.assertIn("INTERVENTION MANUELLE", texte)
        self.executer(FLUX.format(d1=d1, d2=d2), "lu")
        self.assertEqual(self.executer(FLUX.format(d1=d1, d2=d2), "verifier")[0], 0)

    def test_news_simple_code_10(self):
        d1, d2 = self.dates(90, 3)   # la news « manuelle » est trop vieille (> 30 jours)
        self.assertEqual(self.executer(FLUX.format(d1=d1, d2=d2), "verifier")[0], 10)

    def test_pas_de_reseau_ne_bloque_pas(self):
        self.assertEqual(self.executer(None, "verifier")[0], 0)


class Complements(unittest.TestCase):
    """Dépendances oubliées par des paquets AUR (paquets/complements)."""
    def test_logitheque(self):
        g = charger("foyer-logitheque")
        g["FOYER_DIR"] = RACINE
        self.assertEqual(g["complements"]("openmodelica-bin"), ["qt6-httpserver"])
        self.assertEqual(g["complements"]("inconnu"), [])

    def test_shell(self):
        sortie = subprocess.run(
            ["bash", "-c", 'source modules/commun.sh; complements_aur openmodelica-bin; complements_aur inconnu'],
            cwd=RACINE, env={**os.environ, "FOYER_DIR": str(RACINE)},
            capture_output=True, text=True).stdout
        self.assertEqual(sortie.split(), ["qt6-httpserver"])


class Compilation(unittest.TestCase):
    def test_se_compile(self):
        f = charger("foyer-logitheque")["se_compile"]
        self.assertTrue(f({"source": "aur", "id": "handy"}))
        self.assertFalse(f({"source": "aur", "id": "handy-bin"}))
        self.assertFalse(f({"source": "flathub", "id": "org.fritzing.Fritzing"}))
        # Dépendances de construction connues
        self.assertTrue(f({"source": "aur", "id": "handy", "makedepends": ["cargo", "cmake>=3"]}))
        self.assertFalse(f({"source": "aur", "id": "claude-desktop", "makedepends": []}))


DEPOT = str(RACINE)


class Recompiler(unittest.TestCase):
    """foyer : les paquets -bin et ceux déjà recompilés sans effet ne sont pas proposés."""
    def test_filtrage(self):
        with tempfile.TemporaryDirectory() as d:
            faux = os.path.join(d, "bin"); os.makedirs(faux)
            for nom, corps in {
                "checkrebuild": "printf 'foreign\\tnvidia-580xx-utils\\nforeign\\topenmodelica-bin\\nforeign\\thandy\\nextra\\tqt6-svg\\n'",
                "pacman": 'echo "$2 1.0-1"',
            }.items():
                with open(os.path.join(faux, nom), "w") as f:
                    f.write("#!/bin/sh\n" + corps + "\n")
                os.chmod(os.path.join(faux, nom), 0o755)
            etat = os.path.join(d, "etat", "foyer"); os.makedirs(etat)
            with open(os.path.join(etat, "recompiles-sans-effet"), "w") as f:
                f.write("nvidia-580xx-utils 1.0-1\n")
            script = ('FOYER_DIR=' + DEPOT + ' source ' + DEPOT + '/modules/commun.sh; '
                      'eval "$(sed -n \'/^FOYER_RECOMPILES=/,/^signaler_recompiler()/p\' ' + DEPOT + '/bin/foyer | sed \'$d\')"; '
                      'aur_a_recompiler')
            env = dict(os.environ, PATH=faux + ":" + os.environ["PATH"], XDG_STATE_HOME=os.path.join(d, "etat"),
                       FOYER_CONFIG=os.path.join(d, "conf"))
            sortie = subprocess.run(["bash", "-c", script], env=env, capture_output=True, text=True)
            self.assertEqual(sortie.stdout.split(), ["handy"], sortie.stderr)
            # Nouvelle version du paquet : de nouveau proposé
            with open(os.path.join(faux, "pacman"), "w") as f:
                f.write('#!/bin/sh\necho "$2 2.0-1"\n')
            sortie = subprocess.run(["bash", "-c", script], env=env, capture_output=True, text=True)
            self.assertEqual(sorted(sortie.stdout.split()), ["handy", "nvidia-580xx-utils"], sortie.stderr)


class ReseauxConfiance(unittest.TestCase):
    """Pare-feu : règles « Foyer confiance » refaites à chaque connexion, réseaux privés seulement."""
    def lancer(self, liste, regles_existantes, routes):
        with tempfile.TemporaryDirectory() as d:
            faux = os.path.join(d, "bin"); os.makedirs(faux)
            journal = os.path.join(d, "ufw.log")
            scripts = {
                "ufw": 'if [ "$1" = status ]; then printf "%s" "$REGLES"; else echo "$@" >> ' + journal + '; fi',
                "nmcli": "printf 'aaaa:wlo1\\nbbbb:enp0s1\\ncccc:\\n'",
                "ip": 'case "$5" in wlo1) printf "%s" "$ROUTES_WLO1";; enp0s1) echo 81.0.0.0/24;; esac',
            }
            for nom, corps in scripts.items():
                with open(os.path.join(faux, nom), "w") as f:
                    f.write("#!/bin/sh\n" + corps + "\n")
                os.chmod(os.path.join(faux, nom), 0o755)
            fichier = os.path.join(d, "liste")
            with open(fichier, "w") as f:
                f.write(liste)
            env = dict(os.environ, PATH=faux + ":" + os.environ["PATH"], FOYER_CONFIANCE_LISTE=fichier,
                       REGLES=regles_existantes, ROUTES_WLO1=routes)
            subprocess.run(["bash", DEPOT + "/defaults/systeme/reseaux-confiance", "wlo1", "up"], env=env, check=True)
            try:
                with open(journal) as f:
                    return f.read().splitlines()
            except OSError:
                return []

    def test_reseau_de_confiance(self):
        regles = ("[ 1] 1714:1764/tcp  ALLOW IN  192.168.0.0/16  # KDE Connect\n"
                  "[ 2] Anywhere      ALLOW IN  192.168.1.0/24  # Foyer confiance\n"
                  "[ 3] Anywhere      ALLOW IN  10.0.0.0/24     # Foyer confiance\n")
        appels = self.lancer("aaaa\nbbbb\n", regles, "192.168.1.0/24 proto kernel scope link src 192.168.1.20\n")
        # Anciennes règles retirées de la dernière à la première, KDE Connect intact
        self.assertEqual(appels[:2], ["--force delete 3", "--force delete 2"])
        # Wi-Fi de confiance : son réseau ; bbbb (adresse publique) : rien
        self.assertEqual(appels[2:], ["allow from 192.168.1.0/24 comment Foyer confiance"])

    def test_aucun_reseau(self):
        appels = self.lancer("", "[ 1] Anywhere ALLOW IN 192.168.1.0/24 # Foyer confiance\n", "192.168.1.0/24\n")
        self.assertEqual(appels, ["--force delete 1"])

    def test_evenement_ignore(self):
        with tempfile.TemporaryDirectory() as d:
            r = subprocess.run(["bash", DEPOT + "/defaults/systeme/reseaux-confiance", "wlo1", "hostname"],
                               env=dict(os.environ, PATH="/nonexistent:/usr/bin:/bin"), capture_output=True)
            self.assertEqual(r.returncode, 0)


class Sonos(unittest.TestCase):
    """foyer-sonos : ne règle que le groupe qui joue la musique du PC."""
    def setUp(self):
        sys.path.insert(0, str(RACINE / "tests"))
        from faux_sonos import FauxSonos
        self.FauxSonos = FauxSonos
        self.dossier = tempfile.TemporaryDirectory()
        d = self.dossier.name
        self.faux_bin = os.path.join(d, "bin"); os.makedirs(self.faux_bin)
        # Lecteur du PC (MPRIS) et adresses : simulés ; qs (pastille) : noté
        self.ecrire("playerctl", 'echo "$TITRE_PC"')
        self.ecrire("ip", "echo '2: wlo1    inet 192.0.2.10/24 brd 192.0.2.255 scope global wlo1'")
        self.ecrire("qs", 'echo "$@" >> ' + os.path.join(d, "qs.log"))
        self.addCleanup(self.dossier.cleanup)

    def ecrire(self, nom, corps):
        with open(os.path.join(self.faux_bin, nom), "w") as f:
            f.write("#!/bin/sh\n" + corps + "\n")
        os.chmod(os.path.join(self.faux_bin, nom), 0o755)

    def lancer(self, enceinte, *args, titre="Bohemian Rhapsody"):
        env = dict(os.environ, PATH=self.faux_bin + ":" + os.environ["PATH"], XDG_RUNTIME_DIR=self.dossier.name,
                   FOYER_SONOS_HOTES=enceinte.hote, TITRE_PC=titre)
        return subprocess.run([sys.executable, str(BIN / "foyer-sonos"), *args], env=env, capture_output=True, text=True)

    def test_volume_pendant_diffusion(self):
        e = self.FauxSonos(source="http://198.51.100.7/autre")   # flux venu d'ailleurs, même titre
        self.addCleanup(e.fermer)
        r = self.lancer(e, "volume", "+5")
        self.assertEqual((r.returncode, r.stdout.strip()), (0, "35"), r.stderr)
        self.assertEqual(e.etat["volume"], 35)
        r = self.lancer(e, "volume", "-10")
        self.assertEqual(e.etat["volume"], 25)
        r = self.lancer(e, "volume", "60")
        self.assertEqual(e.etat["volume"], 60)

    def test_flux_servi_par_le_pc(self):
        e = self.FauxSonos(titre="Autre chose", source="http://192.0.2.10:8080/flux")
        self.addCleanup(e.fermer)
        self.assertEqual(self.lancer(e, "volume", "+5", titre="").returncode, 0)

    def test_enceinte_qui_joue_autre_chose(self):
        e = self.FauxSonos(titre="Radio du matin", source="x-sonos-http:radio")
        self.addCleanup(e.fermer)
        r = self.lancer(e, "volume", "+5")
        self.assertEqual(r.returncode, 3)          # le PC garde ses touches
        self.assertEqual(e.etat["volume"], 30)     # l'enceinte n'est pas touchée

    def test_enceinte_a_l_arret(self):
        e = self.FauxSonos(joue=False)
        self.addCleanup(e.fermer)
        self.assertEqual(self.lancer(e, "volume", "+5").returncode, 3)

    def test_muet(self):
        e = self.FauxSonos()
        self.addCleanup(e.fermer)
        self.assertEqual(self.lancer(e, "muet").returncode, 0)
        self.assertTrue(e.etat["muet"])
        self.lancer(e, "volume", "+5")              # monter le son rallume
        self.assertFalse(e.etat["muet"])

    def test_etat(self):
        e = self.FauxSonos(nom="Cuisine")
        self.addCleanup(e.fermer)
        d = json.loads(self.lancer(e, "etat").stdout)
        g = d["groupes"][0]
        self.assertEqual((g["nom"], g["volume"], g["duPc"]), ("Cuisine", 30, True))
        self.assertEqual(len(g["membres"]), 1)      # caisson (invisible) pas compté

    def test_rapide_sans_liste(self):
        # Sans liste gardée : la recherche part en fond, la touche rend la main tout de suite
        e = self.FauxSonos()
        self.addCleanup(e.fermer)
        r = self.lancer(e, "volume", "+5", "--rapide")
        self.assertEqual(r.returncode, 3)


class Memoire(unittest.TestCase):
    """foyer-memoire : la lecture du journal est acceptée par journalctl
    (« -u » suivi de « + » est refusé et arrêtait la surveillance)."""
    def test_filtre_journal(self):
        import re as _re
        code = (BIN / "foyer-memoire").read_text()
        appel = _re.search(r'Popen\(\[("journalctl".*?)\]', code, _re.S).group(1)
        args = _re.findall(r'"([^"]*)"', appel)
        self.assertIn("+", args)
        i = args.index("+")
        self.assertNotEqual(args[i - 2], "-u")
        self.assertTrue("=" in args[i - 1] and "=" in args[i + 1])


class Telephone(unittest.TestCase):
    """foyer-telephone : fichiers reçus par KDE Connect."""
    def setUp(self):
        self.g = charger("foyer-telephone")

    def test_signal(self):
        debut = "/modules/kdeconnect/devices/ab12/share: org.kde.kdeconnect.device.share.shareReceived "
        lire = self.g["fichier_recu"]
        self.assertEqual(str(lire(debut + "('file:///home/e/T%C3%A9l/a b%23.jpg',)\n")), "/home/e/Tél/a b#.jpg")
        self.assertEqual(str(lire(debut + """("file:///home/e/l'été.jpg",)\n""")), "/home/e/l'été.jpg")
        # Lien, texte ouvert dans l'éditeur, autre signal : rien à annoncer
        self.assertIsNone(lire(debut + "('https://exemple.fr/',)"))
        self.assertIsNone(lire(debut + "('/tmp/kdeconnect-abc.txt',)"))
        self.assertIsNone(lire("/modules/kdeconnect: org.kde.kdeconnect.daemon.deviceListChanged ()"))

    def test_batterie(self):
        p = self.g["propriete"]
        t = "({'charge': <82>, 'isCharging': <false>, 'name': <\"L'appareil\">, 'type': <'phone'>, 'n': <int32 4>},)"
        self.assertEqual([p(t, k) for k in ("charge", "isCharging", "name", "type", "n", "absent")],
                         ["82", "false", "L'appareil", "phone", "4", None])

    def test_message(self):
        un = self.g["message"]([Path("/h/Téléchargements/a.jpg")])
        self.assertEqual((un[0], un[2]), ("Image reçue", "/h/Téléchargements/a.jpg"))
        self.assertEqual(self.g["message"]([Path("/h/T/a.pdf")])[0], "Fichier reçu")
        self.assertEqual(self.g["message"]([Path(f"/h/T/{i}.jpg") for i in range(5)])[:2],
                         ("5 fichiers reçus", "0.jpg, 1.jpg, 2.jpg…"))


class FlatpakX11(unittest.TestCase):
    """Appli Flatpak sans prise Wayland : forcée en X11 (sinon Electron quitte)."""
    def essai(self, permissions):
        g = charger("foyer-logitheque")
        appels = []
        def fausse_sortie(cmd, delai=20):
            appels.append(cmd)
            return permissions if cmd[1] == "info" else ""
        g["sortie"] = fausse_sortie
        return g["corriger_flatpak"]("cc.arduino.IDE2"), appels

    def test_x11_seul(self):
        ok, appels = self.essai("[Context]\nshared=network;ipc;\nsockets=x11;pulseaudio;\n")
        self.assertTrue(ok)
        self.assertIn("--env=ELECTRON_OZONE_PLATFORM_HINT=x11", appels[-1])

    def test_wayland(self):
        ok, appels = self.essai("[Context]\nsockets=wayland;fallback-x11;pulseaudio;\n")
        self.assertFalse(ok)
        self.assertEqual(len(appels), 1)


class Memoire(unittest.TestCase):
    def setUp(self):
        self.g = charger("foyer-memoire")

    def test_message_earlyoom(self):
        l = 'sending SIGTERM to process 4242 uid 1000 "Isolated Web Co": oom_score 812, VmRSS 2311 MiB, cmdline "/usr/lib/firefox/firefox -contentproc -isForBrowser"'
        m = self.g["EARLYOOM"].search(l)
        self.assertEqual(m.group(3), "Isolated Web Co")
        self.assertEqual(self.g["nom_lisible"](m.group(3), m.group(5)), ("un onglet de Firefox", True))

    def test_message_noyau(self):
        l = "Out of memory: Killed process 1234 (java) total-vm:5000kB, anon-rss:2048000kB, file-rss:0kB"
        self.assertEqual(self.g["NOYAU"].search(l).group(2), "java")

    def test_tailles(self):
        self.assertEqual(self.g["taille"](2311), "2,3 Go")
        self.assertEqual(self.g["taille"](512), "512 Mo")


class Webapp(DossierPerso):
    def setUp(self):
        super().setUp()
        self.env["XDG_DATA_HOME"] = str(self.home / ".local/share")

    def test_ajouter_retirer(self):
        r = self.lancer(BIN / "foyer-webapp", "ajouter", "Wiki", "fr.wikipedia.org/wiki/")
        self.assertEqual(r.returncode, 0, r.stderr)
        raccourci = self.home / ".local/share/applications/foyer-web-wiki.desktop"
        texte = raccourci.read_text()
        self.assertIn("Exec=", texte)
        self.assertIn("lancer wiki", texte)
        self.assertIn("StartupWMClass=chrome-fr.wikipedia.org__wiki-Default", texte)
        liste = json.loads(self.lancer(BIN / "foyer-webapp", "liste").stdout)
        self.assertEqual(liste[0]["url"], "https://fr.wikipedia.org/wiki/")
        self.lancer(BIN / "foyer-webapp", "retirer", "wiki")
        self.assertFalse(raccourci.exists())
        self.assertEqual(json.loads(self.lancer(BIN / "foyer-webapp", "liste").stdout), [])

    def test_adresse_invalide(self):
        r = self.lancer(BIN / "foyer-webapp", "ajouter", "X", "https://")
        self.assertNotEqual(r.returncode, 0)

    def test_modeles(self):
        m = json.loads(self.lancer(BIN / "foyer-webapp", "modeles").stdout)
        self.assertTrue(any(x["nom"] == "Office 365" for x in m))


class Disposition(DossierPerso):
    def test_modules_widgets_defaut(self):
        f = self.home / ".config/foyer/disposition.json"
        m = {"rangees": [["entete"], ["recherche"], ["cassette"]], "tiroir": ["meteo"], "position": "gauche"}
        self.lancer(BIN / "foyer-reglages", "disposition", "modules=" + json.dumps(m))
        d = json.loads(f.read_text())
        self.assertEqual(d["position"], "gauche")
        self.lancer(BIN / "foyer-reglages", "disposition", "widgets.musique=0")
        d = json.loads(f.read_text())
        self.assertNotIn("cassette", sum(d["rangees"], []))
        self.assertIn("cassette", d["tiroir"])
        self.lancer(BIN / "foyer-reglages", "disposition", "defaut")
        d = json.loads(f.read_text())
        self.assertNotIn("rangees", d)
        self.assertIn("entete", d)   # les autres réglages restent


if __name__ == "__main__":
    unittest.main()


class Mesure(unittest.TestCase):
    """foyer-mesure : attente de la fenêtre via le socket d'événements de
    Hyprland (simulé), fermeture par adresse, affichage avec comparaison."""

    def test_fenetre_attendue_puis_fermee(self):
        import socket
        import threading
        m = charger("foyer-mesure")
        with tempfile.TemporaryDirectory() as d:
            chemin = os.path.join(d, "s.sock")
            serveur = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            serveur.bind(chemin)
            serveur.listen(1)

            def hyprland():
                c, _ = serveur.accept()
                # Une autre fenêtre d'abord (ignorée : mauvaise classe), puis la bonne
                c.sendall(b"workspace>>2\nopenwindow>>abc1,1,firefox,Autre\n")
                c.sendall(b"openwindow>>5f2e,1,foot,foot\n")
                c.close()
            threading.Thread(target=hyprland, daemon=True).start()
            lances, fermes = [], []
            from unittest import mock
            with mock.patch.object(subprocess, "Popen", lambda cmd, **k: lances.append(cmd)), \
                    mock.patch.object(subprocess, "run", lambda cmd, **k: fermes.append(cmd)), \
                    mock.patch.object(m["time"], "sleep", lambda s: None):
                ms = m["lancer_et_attendre"](["foot"], "foot", chemin, delai=3)
        self.assertIsNotNone(ms)
        self.assertTrue(lances[0][0].endswith("foyer-lancer"))
        self.assertEqual(lances[0][1], "--")
        self.assertEqual(len(fermes), 1)
        self.assertIn("address:0x5f2e", fermes[0][-1])

    def test_affichage_et_comparaison(self):
        m = charger("foyer-mesure")
        r = {"quand": "x", "hub": {"etapes": [{"etape": "ouverture", "action": 3, "premiereImage": 40, "images": 40, "perdues": 2, "pire": 50, "normale": 16}]},
             "applis": {"applis": [{"appli": "Terminal", "premiere": 300, "seconde": 200, "dejaOuverte": False}]},
             "memoire": 200 * 1048576}
        av = {"hub": {"etapes": [{"etape": "ouverture", "action": 3, "premiereImage": 90}]},
              "applis": {"applis": [{"appli": "Terminal", "premiere": 300}]}, "memoire": 260 * 1048576}
        sortie = io.StringIO()
        ancien, sys.stdout = sys.stdout, sortie
        try:
            m["afficher"](r, av)
        finally:
            sys.stdout = ancien
        t = sortie.getvalue()
        self.assertIn("Ouverture du hub", t)
        self.assertIn("−50 ms", t)
        self.assertIn("comme avant", t)
        self.assertIn("−60 Mo", t)


class PressePapier(DossierPerso):
    """foyer-presse-papier avec un faux cliphist : copie sensible ignorée,
    épingler / désépingler, aperçu des images."""

    def setUp(self):
        super().setUp()
        b = self.home / "bin"
        b.mkdir()
        (b / "cliphist").write_text('#!/bin/sh\n'
            'case "$1" in\n'
            '  list) printf "12\\tsudo pacman -Syu\\n11\\t[[ binary data 12 KiB png 640x480 ]]\\n" ;;\n'
            '  decode) [ "$2" = 12 ] && printf "sudo pacman -Syu" || printf "\\211PNG\\377" ;;\n'
            '  store) cat > "$HOME/stocke" ;;\n'
            'esac\n')
        (b / "cliphist").chmod(0o755)
        self.env["PATH"] = str(b) + ":" + self.env["PATH"]

    def outil(self, *a, entree=None, env=None):
        return subprocess.run([sys.executable, str(BIN / "foyer-presse-papier"), *a], input=entree,
                              env=env or self.env, capture_output=True, text=True)

    def test_sensible_non_garde(self):
        self.outil("garder", entree="motdepasse", env=dict(self.env, CLIPBOARD_STATE="sensitive"))
        self.assertFalse((self.home / "stocke").exists())
        self.outil("garder", entree="bonjour", env=dict(self.env, CLIPBOARD_STATE="data"))
        self.assertEqual((self.home / "stocke").read_text(), "bonjour")

    def test_liste_et_epingles(self):
        d = json.loads(self.outil("liste").stdout)
        self.assertEqual(d["historique"][1]["texte"], "Image PNG 640x480")
        self.assertTrue(d["historique"][1]["image"])
        self.outil("epingler", "12")
        self.assertNotEqual(self.outil("epingler", "11").returncode, 0)  # image : refusée
        d = json.loads(self.outil("liste").stdout)
        self.assertEqual(d["epingles"], ["sudo pacman -Syu"])
        self.assertEqual(oct((self.home / ".config/foyer/presse-papier.json").stat().st_mode & 0o777), "0o600")
        self.outil("desepingler", "0")
        self.assertEqual(json.loads(self.outil("liste").stdout)["epingles"], [])


class Lanceur(DossierPerso):
    """foyer-lancer : uwsm-app si les tubes de son démon existent, sinon uwsm app
    (et le démon est démarré pour la suite). Jamais « uwsm-app ping » : hors
    terminal, la réponse part en notification."""
    def essai(self, avec_demon):
        b = self.home / "bin"
        b.mkdir(exist_ok=True)
        run = self.home / "run"
        run.mkdir(exist_ok=True)
        journal = self.home / "appels"
        (b / "uwsm").write_text('#!/bin/sh\necho "uwsm $*"\n')
        (b / "uwsm-app").write_text('#!/bin/sh\necho "uwsm-app $*"\n')
        (b / "systemctl").write_text('#!/bin/sh\necho "systemctl $*" >> %s\n' % journal)
        for f in ("uwsm", "uwsm-app", "systemctl"):
            (b / f).chmod(0o755)
        for tube in ("uwsm-app-daemon-in", "uwsm-app-daemon-out"):
            if avec_demon and not (run / tube).exists():
                os.mkfifo(run / tube)
        env = dict(self.env, PATH=str(b) + ":/usr/bin:/bin", XDG_RUNTIME_DIR=str(run))
        sortie = subprocess.run([str(BIN / "foyer-lancer"), "-s", "b", "--", "foot"], env=env, capture_output=True, text=True).stdout.strip()
        return sortie, journal.read_text() if journal.exists() else ""

    def test_demon(self):
        self.assertEqual(self.essai(True), ("uwsm-app -s b -- foot", ""))

    def test_repli(self):
        sortie, appels = self.essai(False)
        self.assertEqual(sortie, "uwsm app -s b -- foot")
        self.assertIn("start --no-block wayland-wm-app-daemon.service", appels)


class Taches(DossierPerso):
    """foyer-taches : une tâche tourne hors de qui l'a lancée, son état et sa
    sortie restent lisibles, un échec garde la dernière ligne d'erreur, une
    tâche dont le processus a disparu est marquée interrompue."""

    def outil(self, *a):
        # Processus détaché plutôt qu'une unité systemd (test sans session), sans notification
        env = dict(self.env, FOYER_TACHES_SANS_SYSTEMD="1")
        return subprocess.run([sys.executable, str(BIN / "foyer-taches"), *a], env=env, capture_output=True, text=True)

    def attendre(self, ident, secondes=10):
        import time
        fin = time.time() + secondes
        while time.time() < fin:
            for t in json.loads(self.outil("liste").stdout):
                if t["id"] == ident and t["etat"] not in ("en-attente", "en-cours"):
                    return t
            time.sleep(0.1)
        self.fail("tâche jamais finie")

    def test_reussite(self):
        self.outil("lancer", "--id", "essai:ok", "--titre", "Essai", "--nom", "truc", "--", "sh", "-c", "echo bonjour")
        t = self.attendre("essai:ok")
        self.assertEqual((t["etat"], t["code"], t["nom"]), ("finie", 0, "truc"))
        self.assertIn("bonjour", self.outil("journal", "essai:ok").stdout)

    def test_echec(self):
        self.outil("lancer", "--id", "essai:ko", "--titre", "Essai", "--", "sh", "-c", "echo 'paquet introuvable' >&2; exit 3")
        t = self.attendre("essai:ko")
        self.assertEqual((t["etat"], t["code"]), ("echec", 3))
        self.assertEqual(t["erreur"], "paquet introuvable")

    def test_interrompue(self):
        d = self.home / ".local/state/foyer/taches"
        d.mkdir(parents=True)
        (d / "essai_mort.json").write_text(json.dumps({"id": "essai:mort", "titre": "x", "etat": "en-cours", "debut": 1, "pid": 999999}))
        t = [t for t in json.loads(self.outil("liste").stdout) if t["id"] == "essai:mort"][0]
        self.assertEqual(t["etat"], "interrompue")


class Bureaux(DossierPerso):
    """foyer-bureaux avec un faux hyprctl : passer un bureau en flottant rend
    ses fenêtres flottantes, revenir en tuiles ne range que celles que Foyer
    a rendues flottantes (pas une boîte de dialogue flottante par nature)."""

    def setUp(self):
        super().setUp()
        b = self.home / "bin"
        b.mkdir()
        self.etat = self.home / "fenetres.json"
        self.etat.write_text(json.dumps([
            {"address": "0xa1", "workspace": {"id": 2}, "floating": False},
            {"address": "0xa2", "workspace": {"id": 2}, "floating": True},   # dialogue
            {"address": "0xb1", "workspace": {"id": 3}, "floating": False}]))
        (b / "hyprctl").write_text('''#!/usr/bin/env python3
import json, re, sys
f = "%s"
a = sys.argv[1:]
c = json.load(open(f))
if a[:2] == ["-j", "clients"]: print(json.dumps(c))
elif a[:2] == ["-j", "activeworkspace"]: print(json.dumps({"id": 2}))
elif a[:2] == ["-j", "workspaces"]: print(json.dumps([{"id": 2}, {"id": 3}]))
elif a[0] == "dispatch" and "float" in a[1]:
    adr = re.search(r"address:(0x\\w+)", a[1]).group(1)
    for x in c:
        if x["address"] == adr: x["floating"] = not x["floating"]
    json.dump(c, open(f, "w"))
''' % self.etat)
        (b / "hyprctl").chmod(0o755)
        self.env["PATH"] = str(b) + ":" + self.env["PATH"]

    def outil(self, *a):
        return subprocess.run([sys.executable, str(BIN / "foyer-bureaux"), *a], env=self.env, capture_output=True, text=True)

    def flottantes(self):
        return {c["address"]: c["floating"] for c in json.loads(self.etat.read_text())}

    def test_aller_retour(self):
        self.assertEqual(self.outil("basculer").stdout.strip(), "flottant")
        self.assertEqual(self.flottantes(), {"0xa1": True, "0xa2": True, "0xb1": False})
        self.assertEqual(self.outil("basculer", "2").stdout.strip(), "tuiles")
        self.assertEqual(self.flottantes(), {"0xa1": False, "0xa2": True, "0xb1": False})

    def test_nouvelle_fenetre_suit_le_bureau(self):
        self.outil("mode", "3", "flottant")
        c = json.loads(self.etat.read_text())
        c.append({"address": "0xb2", "workspace": {"id": 3}, "floating": False})
        self.etat.write_text(json.dumps(c))
        self.outil("fenetre", "b2")
        self.assertTrue(self.flottantes()["0xb2"])
        etat = json.loads(self.outil("etat").stdout)
        self.assertEqual(etat["modes"], {"3": "flottant"})

    def test_reglages_et_etat_separes(self):
        """Les réglages restent dans ~/.config, la liste des fenêtres dans ~/.local/state."""
        self.outil("basculer")
        reglages = json.loads((self.home / ".config/foyer/bureaux.json").read_text())
        self.assertNotIn("flottees", reglages)
        self.assertEqual(json.loads((self.home / ".local/state/foyer/bureaux-flottees.json").read_text()), ["0xa1"])

    def test_ancienne_liste_reprise(self):
        (self.home / ".config/foyer/bureaux.json").write_text(json.dumps({"modes": {"2": "flottant"}, "flottees": ["0xa1"]}))
        self.outil("basculer", "2")
        self.assertEqual(self.flottantes(), {"0xa1": False, "0xa2": True, "0xb1": False})
        self.assertNotIn("flottees", json.loads((self.home / ".config/foyer/bureaux.json").read_text()))
