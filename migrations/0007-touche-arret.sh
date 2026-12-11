#!/usr/bin/env bash
# Touche « ARRÊT » (éteindre, redémarrer, veille…) dans l'atelier du hub : ajoutée
# à la fin des touches choisies, si l'utilisateur a déjà personnalisé la liste
# (sinon la liste par défaut la contient déjà). Le reste du fichier est gardé.
set -euo pipefail
f="${XDG_CONFIG_HOME:-$HOME/.config}/foyer/disposition.json"
[[ -f "$f" ]] || exit 0
command -v jq >/dev/null || exit 0
jq -e '(.atelier | type) == "array" and (.atelier | index("arret") | not)' "$f" >/dev/null 2>&1 || exit 0
tmp="$(mktemp "$f.XXXXXX")"
jq '.atelier += ["arret"]' "$f" >"$tmp" && mv -f "$tmp" "$f" || rm -f "$tmp"
