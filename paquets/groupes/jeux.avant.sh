#!/usr/bin/env bash
# Avant le groupe « jeux » : active le dépôt multilib d'Arch (bibliothèques
# 32 bits dont Steam et Wine ont besoin) et installe les pilotes graphiques
# 32 bits qui vont avec la carte, pour que Steam ne pose aucune question.
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"

if ! grep -q '^\[multilib\]' /etc/pacman.conf; then
  info "Activation du dépôt multilib (bibliothèques 32 bits)"
  sudo cp /etc/pacman.conf /etc/pacman.conf.avant-jeux
  sudo sed -i '/^#\[multilib\]$/,/^#Include/ s/^#//' /etc/pacman.conf
  if ! grep -q '^\[multilib\]' /etc/pacman.conf; then
    printf '\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n' | sudo tee -a /etc/pacman.conf >/dev/null
  fi
  sudo pacman -Sy --noconfirm
fi

gpu="$(lspci -nn | grep -Ei 'vga|3d|display' || true)"
paquets=(lib32-mesa)
grep -qi intel <<<"$gpu" && paquets+=(lib32-vulkan-intel)
grep -Eqi 'amd|ati|radeon' <<<"$gpu" && paquets+=(lib32-vulkan-radeon)
if grep -qi nvidia <<<"$gpu"; then
  if pacman -Q nvidia-580xx-utils >/dev/null 2>&1; then
    aur_installer lib32-nvidia-580xx-utils
  else
    paquets+=(lib32-nvidia-utils)
  fi
fi
pacman_installer "${paquets[@]}"
