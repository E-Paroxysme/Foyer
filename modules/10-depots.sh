#!/usr/bin/env bash
# Réglages de pacman et installation de yay (pour l'AUR).
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"

info "Réglages de pacman (couleurs, téléchargements parallèles)"
sudo sed -i 's/^#Color$/Color/' /etc/pacman.conf
sudo sed -i 's/^#\?ParallelDownloads.*/ParallelDownloads = 10/' /etc/pacman.conf

# Miroirs : les plus rapides parmi les miroirs HTTPS à jour de France et des pays
# voisins, choisis par reflector une fois par semaine (et tout de suite s'ils ont
# plus de 7 jours). En cas d'échec, l'ancienne liste est gardée.
choisir_miroirs() {
  local liste=/etc/pacman.d/mirrorlist
  ecrire_systeme /etc/xdg/reflector/reflector.conf <<'CONF' || true
# Géré par Foyer : miroirs HTTPS à jour, les 10 plus rapides de France et alentours
--save /etc/pacman.d/mirrorlist
--protocol https
--country France,Germany,Switzerland,Belgium,Luxembourg
--age 12
--latest 20
--fastest 10
--sort rate
CONF
  activer_service reflector.timer
  if grep -q '^# With: *reflector' "$liste" 2>/dev/null && [[ -z "$(find "$liste" -mtime +7 2>/dev/null)" ]]; then
    info "Miroirs déjà choisis cette semaine"
    return 0
  fi
  info "Choix des miroirs les plus rapides (reflector, une trentaine de secondes)…"
  sudo cp -f "$liste" "$liste.avant-reflector"
  if timeout 120 sudo reflector @/etc/xdg/reflector/reflector.conf >/dev/null 2>&1 \
     && grep -q '^Server' "$liste"; then
    info "Miroirs : $(grep -c '^Server' "$liste") retenus"
  else
    sudo cp -f "$liste.avant-reflector" "$liste"
    avertir "Choix des miroirs impossible (réseau ?) : on garde la liste actuelle."
  fi
}
command -v reflector >/dev/null && choisir_miroirs

info "Mise à jour du système"
sudo pacman -Syu --noconfirm
if ! command -v reflector >/dev/null; then
  pacman_installer reflector
  choisir_miroirs
fi

pacman_installer base-devel git

if ! command -v yay >/dev/null 2>&1; then
  info "Installation de yay (accès à l'AUR)"
  tmp="$(mktemp -d)"
  git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
  (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
  rm -rf "$tmp"
else
  info "yay déjà présent"
fi

# Applications installées depuis l'AUR et Flathub (logithèque comprise) : mises
# à jour en même temps que le système.
if [[ -n "$(pacman -Qqm 2>/dev/null)" ]]; then
  info "Mise à jour des paquets AUR"
  yay -Sua --noconfirm --answerdiff None --answerclean None \
    || avertir "Certains paquets AUR n'ont pas pu être mis à jour (voir : yay -Sua)."
fi
if command -v flatpak >/dev/null; then
  info "Mise à jour des applications Flatpak"
  sudo flatpak update -y --noninteractive >/dev/null || avertir "Mise à jour Flatpak incomplète (voir : flatpak update)."
fi
