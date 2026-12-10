#!/usr/bin/env bash
# Rattrape les dépendances oubliées par certains paquets AUR déjà installés
# (paquets/complements) : p. ex. OpenModelica sans qt6-httpserver ne démarre pas.
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"
manque=()
while IFS=: read -r paquet deps; do
  pacman -Q "$paquet" &>/dev/null || continue
  for d in $deps; do
    pacman -Q "$d" &>/dev/null || manque+=("$d")
  done
done < <(lire_liste "$FOYER_DIR/paquets/complements")
[[ ${#manque[@]} -eq 0 ]] && exit 0
info "Dépendances manquantes ajoutées : ${manque[*]}"
pacman_installer "${manque[@]}"
