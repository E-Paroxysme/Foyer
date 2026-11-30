#!/usr/bin/env bash
# Détection du matériel : microcode du processeur et pilotes graphiques.
# Écrit aussi un profil graphique (« eco » ou « normal ») lu par la config Hyprland.
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"

pacman_installer pciutils

cpu="$(grep -m1 'vendor_id' /proc/cpuinfo | awk '{print $3}')"
case "$cpu" in
  GenuineIntel) info "Processeur Intel : microcode intel-ucode"; pacman_installer intel-ucode ;;
  AuthenticAMD) info "Processeur AMD : microcode amd-ucode";     pacman_installer amd-ucode ;;
  *) avertir "Processeur non reconnu ($cpu), pas de microcode installé." ;;
esac

gpu="$(lspci -nn | grep -Ei 'vga|3d|display' || true)"
info "Carte(s) graphique(s) : ${gpu:-aucune détectée}"

profil="normal"

if grep -qi intel <<<"$gpu"; then
  pacman_installer mesa vulkan-intel intel-media-driver libva-intel-driver
  # Générations Intel anciennes (2011-2014) : OpenGL ES 3.0 au mieux, juste le
  # minimum de Hyprland. On coupe le flou et les ombres pour garder de la fluidité.
  if grep -Eqi '2nd Generation|3rd Generation|4th Generation|Sandy|Ivy|Haswell|HD Graphics (2000|3000|2500|4000)' <<<"$gpu"; then
    profil="eco"
  fi
fi

# Identifiant PCI du fabricant (1002 = AMD) : « ati » trouvait aussi « Corporation »
if grep -q '\[1002:' <<<"$gpu"; then
  pacman_installer mesa vulkan-radeon
fi

if grep -qi nvidia <<<"$gpu"; then
  # Le nom de code de la puce dit sa génération : GM = Maxwell (GTX 9xx, MX110/130),
  # GP = Pascal (GTX 10xx, MX150/250/350…). Depuis le pilote 590, Arch ne les
  # gère plus : pilote 580xx de l'AUR. GK et plus ancien : pilote libre nouveau.
  if grep -Eqi 'nvidia.*\bG[MP][0-9]{3}' <<<"$gpu"; then
    info "Carte NVIDIA Maxwell ou Pascal : pilote 580xx (AUR)"
    pacman_installer linux-headers
    aur_installer nvidia-580xx-dkms nvidia-580xx-utils
  elif grep -Eqi 'nvidia.*\b(GK|GF|GT|G[0-9])[0-9]{2,3}' <<<"$gpu"; then
    avertir "Carte NVIDIA ancienne (avant 2014) : pilote libre « nouveau », sans installation."
  else
    info "Carte NVIDIA récente (GTX 16xx, RTX…) : pilote nvidia-open"
    pacman_installer linux-headers nvidia-open-dkms nvidia-utils libva-nvidia-driver
  fi
  # Portable avec deux puces (Intel ou AMD + NVIDIA) : le bureau reste sur la
  # puce économe ; « prime-run jeu » ou Steam lance un jeu sur la NVIDIA.
  if grep -qE '\[(8086|1002):' <<<"$(grep -vi nvidia <<<"$gpu")"; then
    pacman_installer nvidia-prime
  fi
fi

# Écran tactile : clavier à l'écran (caché, touche CLAVIER de l'atelier du hub)
if grep -qs 'ID_INPUT_TOUCHSCREEN=1' /run/udev/data/c13:* 2>/dev/null; then
  info "Écran tactile détecté : clavier à l'écran (wvkbd)"
  command -v wvkbd-deskintl >/dev/null || aur_installer wvkbd-deskintl \
    || avertir "Clavier à l'écran non installé (paquet AUR wvkbd-deskintl)."
fi

mkdir -p "$FOYER_CONFIG/foyer"
echo "$profil" >"$FOYER_CONFIG/foyer/profil-graphique"
info "Profil graphique : $profil"
