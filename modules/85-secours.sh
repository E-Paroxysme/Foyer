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

  # --- Menu « à la Fedora » et image du dernier démarrage réussi -------------
  # GRUB n'attend plus quand le démarrage précédent a réussi ; après une panne,
  # il affiche son menu tout seul, sur une copie de l'image qui a démarré la
  # dernière fois (que les mises à jour ne touchent pas). Il faut que GRUB
  # puisse écrire sa marque : /boot/grub sur une partition FAT (ESP), pas sur
  # Btrfs ni sur le disque chiffré.
  fs_grub="$(findmnt -no FSTYPE --target /boot/grub 2>/dev/null || true)"
  if [[ "$fs_grub" == vfat ]]; then
    regen=0
    sudo install -d -m 755 /usr/local/lib/foyer
    sudo install -m 755 "$FOYER_DIR/defaults/systeme/demarrage-reussi" /usr/local/lib/foyer/demarrage-reussi
    for f in "$FOYER_DIR/defaults/systeme/grub-01_foyer_menu" "$FOYER_DIR/defaults/systeme/grub-41_foyer_secours"; do
      dest="/etc/grub.d/${f##*/grub-}"
      if ! cmp -s "$f" "$dest"; then
        sudo install -m 755 "$f" "$dest"
        regen=1
      fi
    done
    sudo install -m 644 "$FOYER_DIR/defaults/systemd/foyer-demarrage-reussi.service" "$FOYER_DIR/defaults/systemd/foyer-demarrage-reussi.timer" /etc/systemd/system/
    sudo systemctl daemon-reload 2>/dev/null || true
    sudo systemctl enable foyer-demarrage-reussi.timer >/dev/null 2>&1 || true
    [[ -f /boot/grub/grubenv ]] || sudo grub-editenv /boot/grub/grubenv create
    # Le démarrage en cours a réussi (on est en train de s'en servir)
    sudo grub-editenv /boot/grub/grubenv set foyer_ok=1
    if ((regen)); then
      info "Menu de démarrage : plus d'attente, menu automatique après une panne"
      if sudo grub-mkconfig -o /boot/grub/grub.cfg >/dev/null 2>&1; then
        sync
      else
        avertir "grub-mkconfig a échoué : scripts Foyer retirés, menu d'avant remis."
        sudo rm -f /etc/grub.d/01_foyer_menu /etc/grub.d/41_foyer_secours
        sudo grub-mkconfig -o /boot/grub/grub.cfg >/dev/null 2>&1 || true
        sync
      fi
    fi
    # Première copie de l'image qui a démarré (sinon, 45 s après le prochain démarrage)
    sudo systemctl start foyer-demarrage-reussi.service >/dev/null 2>&1 || true
    info "Secours : après une panne, le menu propose « Foyer — dernier démarrage réussi »"
  else
    info "Menu sans attente non installé : /boot/grub n'est pas sur une partition FAT ($fs_grub)"
  fi
else
  avertir "Chargeur de démarrage autre que GRUB : ajoute toi-même une entrée pour linux-lts."
fi
