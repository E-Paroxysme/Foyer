#!/usr/bin/env bash
# Noyau de secours : le noyau LTS (linux-lts) installé à côté du noyau normal.
# Si une mise à jour du noyau ou d'un pilote empêche de démarrer, on choisit
# « Options avancées › linux-lts » dans le menu de démarrage (Échap pendant le
# démarrage pour le faire apparaître). Le noyau normal reste celui par défaut.
# Ne pas l'installer : echo non > ~/.config/foyer/noyau-secours
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"

choix="$(cat "$FOYER_CONFIG/foyer/noyau-secours" 2>/dev/null || echo oui)"
if [[ "$choix" == non ]]; then
  info "Noyau de secours : désactivé (~/.config/foyer/noyau-secours)"
  exit 0
fi
if ! pacman -Q linux >/dev/null 2>&1; then
  info "Noyau de secours : noyau « linux » absent, rien à faire"
  exit 0
fi

change=0
if ! pacman -Q linux-lts >/dev/null 2>&1; then
  info "Noyau de secours (linux-lts) : installation"
  pacman_installer linux-lts
  change=1
fi
# Pilotes compilés pour le noyau (NVIDIA…) : il leur faut aussi les en-têtes LTS.
if grep -q -- '-dkms$' < <(pacman -Qq 2>/dev/null) && ! pacman -Q linux-lts-headers >/dev/null 2>&1; then
  info "Pilotes DKMS : en-têtes du noyau de secours"
  pacman_installer linux-lts-headers
fi

if [[ -f /etc/default/grub ]] && pacman -Q grub >/dev/null 2>&1; then
  # Sans ça, GRUB peut mettre linux-lts en premier (ordre alphabétique inversé).
  if ! grep -q '^GRUB_TOP_LEVEL=' /etc/default/grub; then
    printf '%s\n' '# Géré par Foyer : le noyau normal reste celui lancé par défaut' 'GRUB_TOP_LEVEL="/boot/vmlinuz-linux"' \
      | sudo tee -a /etc/default/grub >/dev/null
    change=1
  fi
  if [[ "$change" == 1 ]] || ! sudo grep -q 'vmlinuz-linux-lts' /boot/grub/grub.cfg 2>/dev/null; then
    info "Menu de démarrage : ajout du noyau de secours"
    sudo grub-mkconfig -o /boot/grub/grub.cfg >/dev/null 2>&1 \
      || avertir "grub-mkconfig a échoué : voir « sudo grub-mkconfig -o /boot/grub/grub.cfg »."
  fi
  info "Secours : Échap au démarrage › Options avancées › linux-lts"
else
  avertir "Chargeur de démarrage autre que GRUB : ajoute toi-même une entrée pour linux-lts."
fi
