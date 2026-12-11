#!/usr/bin/env bash
# L'arrêt est désormais un bouton fixe du coin de l'en-tête du hub : on retire
# la touche « arret » que la migration 0007 avait pu ajouter à l'atelier.
# Le reste de disposition.json est gardé.
set -euo pipefail
f="${XDG_CONFIG_HOME:-$HOME/.config}/foyer/disposition.json"
[[ -f "$f" ]] || exit 0
command -v jq >/dev/null || exit 0
jq -e '(.atelier | type) == "array" and (.atelier | index("arret"))' "$f" >/dev/null 2>&1 || exit 0
tmp="$(mktemp "$f.XXXXXX")"
jq '.atelier -= ["arret"]' "$f" >"$tmp" && mv -f "$tmp" "$f" || rm -f "$tmp"
