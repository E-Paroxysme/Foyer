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
