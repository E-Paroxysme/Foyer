#!/usr/bin/env bash
# Taille de l'affichage « auto » : sur un écran 4K de portable, Hyprland choisit
# 2 (tout est lisible) au lieu de 1 (tout minuscule). Seulement si la taille
# était restée à 100 % (la valeur d'avant) : un autre choix est gardé.
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"
f="$FOYER_CONFIG/foyer/reglages.json"
[[ -f "$f" ]] || exit 0
command -v jq >/dev/null || exit 0
jq -e '(.ecran.echelle // 1) | tostring | . == "1" or . == "1.0"' "$f" >/dev/null 2>&1 || exit 0
"$FOYER_DIR/bin/foyer-reglages" entrees echelle=auto \
  && info "Taille de l'affichage : automatique (selon la finesse de l'écran)" \
  || avertir "Taille de l'affichage non passée en automatique (Réglages › Écran)."
