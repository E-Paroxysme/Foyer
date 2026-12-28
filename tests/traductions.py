#!/usr/bin/env python3
"""Chaque texte de l'interface passé à Langue.t("…") a sa traduction dans
defaults/langues/en.json (le texte français sert de clé), et le fichier est du
JSON valide. Lancer : python3 tests/traductions.py"""
import glob
import json
import re
import sys
from pathlib import Path

R = Path(__file__).resolve().parent.parent
en = json.loads((R / "defaults/langues/en.json").read_text())
cles = set()
for f in glob.glob(str(R / "defaults/quickshell/foyer/*.qml")):
    for m in re.finditer(r'Langue\.t\("((?:[^"\\\n]|\\.)*)"\)', Path(f).read_text()):
        cles.add(json.loads('"' + m.group(1) + '"'))
s = (R / "defaults/quickshell/foyer/Disposition.js").read_text()
bloc = s[s.index("var CATALOGUE"):s.index("};", s.index("var CATALOGUE"))]
cles.update(m.group(2) for m in re.finditer(r'(nom|aide):\s*"([^"]+)"', bloc))
for m in re.finditer(r'variantes:\s*\[([^\]]+)\]', bloc):
    cles.update(re.findall(r'"([^"]+)"', m.group(1)))
s = (R / "defaults/quickshell/foyer/Bibelots.js").read_text()
cles.update(re.findall(r'nom: "([^"]+)"', s))
manque = sorted(c for c in cles if c not in en)
if manque:
    print("Textes sans traduction anglaise (defaults/langues/en.json) :")
    for c in manque:
        print("  " + repr(c))
    sys.exit(1)
print(f"ok   {len(cles)} textes, tous traduits")
