#!/usr/bin/env python3
"""Les raccourcis affichés dans les réglages existent bien dans raccourcis.lua."""
import json
import sys
from pathlib import Path

R = Path(__file__).resolve().parent.parent
lua = (R / "defaults/hypr/raccourcis.lua").read_text(encoding="utf-8")
d = json.loads((R / "defaults/foyer/raccourcis.json").read_text(encoding="utf-8"))
manque = [r["bind"] for g in d["groupes"] for r in g["raccourcis"]
          if r.get("bind") and f'"{r["bind"]}"' not in lua]
if manque:
    print("Raccourcis affichés mais absents de raccourcis.lua :", ", ".join(manque))
    sys.exit(1)
print("raccourcis : OK")

# Raccourcis changés (foyer-reglages raccourci) : refus d'une combinaison déjà
# prise et des raccourcis figés ; table Lua lisible et appliquée par raccourcis.lua.
import os, shutil, subprocess, tempfile
with tempfile.TemporaryDirectory() as h:
    os.makedirs(f"{h}/.config/foyer")
    env = dict(os.environ, HOME=h, XDG_CONFIG_HOME=f"{h}/.config", PATH="/nonexistent:" + os.environ["PATH"])
    def rac(*a):
        return subprocess.run([sys.executable, str(R / "bin/foyer-reglages"), "raccourci", *a], env=env, capture_output=True, text=True)
    fautes = []
    if rac("SUPER + W", "SUPER + G").returncode != 0: fautes.append("changement simple refusé")
    p = rac("SUPER + B", "SUPER + Q")
    if p.returncode == 0 or "Fermer la fenêtre" not in p.stderr: fautes.append("conflit non détecté")
    if rac("CTRL + SPACE", "SUPER + D").returncode == 0: fautes.append("raccourci figé (dictée) changé")
    # Combinaisons faites en boucle ou par pcall dans raccourcis.lua : bureaux, terminal déroulant
    for pris in ("SUPER + 1", "SUPER + SHIFT + 0", "SUPER + eacute", "SUPER + code:12", "SUPER + code:49"):
        if rac("SUPER + W", pris).returncode == 0: fautes.append(f"{pris} accepté alors qu'il est déjà pris")
    if rac("SUPER + E", "SUPER + W").returncode != 0: fautes.append("combinaison libérée non réutilisable")
    lua = Path(f"{h}/.config/hypr/raccourcis-perso.lua").read_text()
    if '["SUPER + W"] = "SUPER + G"' not in lua: fautes.append("table Lua incorrecte")
    interp = shutil.which("lua5.4") or shutil.which("lua")
    if interp:
        faux = Path(h) / "faux.lua"
        faux.write_text('''
local binds = {}
local function objet() return setmetatable({}, {__index = function() return function() return {} end end, __call = function() return {} end}) end
hl = setmetatable({ bind = function(t) binds[t] = true end }, {__index = function(_, k)
  if k == "dsp" then return setmetatable({}, {__index = function() return objet() end}) end
  return function() return {} end end})
local orig = hl.bind
dofile(arg[1])
print(binds["SUPER + G"] and binds["SUPER + W"] and not binds["SUPER + E"] and hl.bind == orig and "ok" or "ko")
''')
        o = subprocess.run([interp, str(faux), str(R / "defaults/hypr/raccourcis.lua")], env=env, capture_output=True, text=True)
        if o.stdout.strip() != "ok": fautes.append("raccourcis.lua n'applique pas la table : " + (o.stdout + o.stderr).strip()[:200])
    if fautes:
        print("Raccourcis changés :", "; ".join(fautes)); sys.exit(1)
    print("raccourcis changés : OK" + ("" if interp else " (sans Lua : raccourcis.lua non exécuté)"))
