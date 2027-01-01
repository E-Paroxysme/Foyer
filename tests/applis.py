#!/usr/bin/env python3
"""Applications aux couleurs du thème (bin/foyer-applis) : textes lisibles pour
chaque thème, fichiers de l'utilisateur gardés, tout se retire."""
import importlib.machinery
import importlib.util
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

R = Path(__file__).resolve().parent.parent
sys.dont_write_bytecode = True
ch = importlib.machinery.SourceFileLoader("applis", str(R / "bin/foyer-applis"))
A = importlib.util.module_from_spec(importlib.util.spec_from_loader("applis", ch))
ch.exec_module(A)
fautes = []


def verif(c, m):
    if not c:
        fautes.append(m)


def fusion(a, b):
    r = dict(a)
    for k, v in b.items():
        r[k] = fusion(r[k], v) if isinstance(v, dict) and isinstance(r.get(k), dict) else v
    return r


defaut = json.loads((R / "defaults/foyer/theme.json").read_text())
themes = {t.stem: fusion(defaut, json.loads(t.read_text())) for t in sorted((R / "defaults/themes").glob("*.json"))}
# Un accent difficile choisi à la main : jaune vif en clair, bleu nuit en sombre
themes["atelier jaune"] = fusion(themes["atelier"], {"couleurs": {"accent": "#ffe14a", "accentTexte": "#ffe14a"}})
themes["braise nuit"] = fusion(themes["braise"], {"couleurs": {"accent": "#1b2a6b"}})
for nom, t in themes.items():
    k = A.couleurs(t)
    for texte, fonds in {"texte": ("fond", "vue", "entete", "cote", "carte", "menu", "bouton"), "pale": ("fond", "vue", "entete"), "surAccent": ("accent",),
                         "surDanger": ("danger",), "surSucces": ("succes",), "accentTexte": ("fond", "vue"), "dangerTexte": ("fond", "vue"), "avisTexte": ("fond", "vue")}.items():
        for f in fonds:
            c = A.contraste(k[texte], k[f])
            verif(c >= 4.4, f"{nom} : {texte} sur {f} = {c:.1f} ({k[texte]} sur {k[f]})")
    g3, g4 = A.css_gtk3(k), A.css_gtk4(k)
    verif(g3.count("{") == g3.count("}") and "<" not in re.sub(r"/\*.*?\*/", "", g3, flags=re.S), f"{nom} : CSS GTK 3 incomplet")
    verif(len(re.findall(r"--[\w-]+: #[0-9a-f]{6};", g4)) >= 35, f"{nom} : variables GTK 4")
    fg = re.search(r"accent_fg_color #(..)(..)(..);", g3)
    verif(len(set(fg.groups())) == 1, f"{nom} : accent_fg_color teinté, Firefox inverserait l'accent")

with tempfile.TemporaryDirectory() as h:
    env = dict(os.environ, HOME=h, XDG_CONFIG_HOME=f"{h}/.config", XDG_DATA_HOME=f"{h}/.local/share", XDG_STATE_HOME=f"{h}/.local/state", PATH="/usr/bin:/bin")
    css, kde, th = Path(f"{h}/.config/gtk-4.0/gtk.css"), Path(f"{h}/.config/kdeglobals"), Path(f"{h}/t.json")

    def outil(*a, theme="atelier", **plus):
        th.write_text(json.dumps(fusion(themes[theme], plus)))
        p = subprocess.run([sys.executable, str(R / "bin/foyer-applis"), *(a or ("appliquer", str(th)))], env=env, capture_output=True, text=True)
        verif(p.returncode == 0, p.stderr[-400:])

    css.parent.mkdir(parents=True)
    css.write_text("window { font-size: 12px; }\n")
    kde.write_text("[General]\nTerminalApplication=foot\n\n[KDE]\nSingleClick=false\n")
    avant = css.read_text(), kde.read_text()
    outil()
    outil(theme="ocean")
    verif(css.read_text().splitlines()[0].startswith("@import") and css.read_text().count("foyer.css") == 1 and avant[0] in css.read_text(), "gtk.css : " + css.read_text())
    k = kde.read_text()
    verif("SingleClick=false" in k and "TerminalApplication=foot" in k and k.count("[Colors:Window]") == 1, "kdeglobals : " + k[:300])
    verif(Path(f"{h}/.local/share/themes/Foyer/gtk-3.0/gtk.css").is_file(), "thème GTK 3 absent")
    outil(applis={"couleurs": False})
    verif((css.read_text(), kde.read_text().strip()) == (avant[0], avant[1].strip()), "interrupteur coupé : fichiers pas remis comme avant")
    verif(not Path(f"{h}/.local/share/themes/Foyer").exists() and not Path(f"{h}/.config/gtk-4.0/foyer.css").exists(), "restes après coupure")
    # Couleurs KDE déjà choisies par l'utilisateur : intouchées
    kde.write_text("[Colors:Window]\nBackgroundNormal=1,2,3\n")
    outil()
    outil("retirer")
    verif(kde.read_text() == "[Colors:Window]\nBackgroundNormal=1,2,3\n", "couleurs KDE de l'utilisateur écrasées")
    # Rien avant : rien après
    css.unlink()
    kde.unlink()
    outil()
    outil("retirer")
    verif(not css.exists() and not kde.exists(), "fichiers vides laissés")

if fautes:
    print("Applications :\n" + "\n".join("  " + f for f in fautes))
    sys.exit(1)
print(f"Applications : {len(themes)} thèmes lisibles, fichiers de l'utilisateur gardés, tout se retire.")
