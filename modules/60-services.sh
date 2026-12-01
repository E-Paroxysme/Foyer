#!/usr/bin/env bash
# Services système à activer.
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"

info "Réseau, Bluetooth, énergie, impression"
activer_service NetworkManager.service
activer_service bluetooth.service
activer_service power-profiles-daemon.service
activer_service cups.socket
activer_service fstrim.timer

info "Son (PipeWire) pour la session utilisateur"
systemctl --user enable pipewire.socket pipewire-pulse.socket wireplumber.service >/dev/null 2>&1 \
  || avertir "Services audio utilisateur non activés (ils démarreront sans doute seuls)."

# Langue des dates : celle de Foyer (fr_FR ou en_GB) doit exister sur le système
if [[ "$(langue_foyer)" == fr ]]; then locale_voulue=fr_FR; else locale_voulue=en_GB; fi
if ! locale -a 2>/dev/null | grep -qi "^$locale_voulue\.utf-\?8$"; then
  info "Dates : langue $locale_voulue ajoutée au système"
  # shellcheck disable=SC2015
  sudo sed -i "s/^#\s*$locale_voulue.UTF-8 UTF-8/$locale_voulue.UTF-8 UTF-8/" /etc/locale.gen \
    && sudo locale-gen >/dev/null \
    || avertir "Impossible de générer la langue $locale_voulue."
fi

# Clavier de la console : seulement s'il n'a jamais été choisi (l'installation
# d'Arch le règle déjà ; on ne remplace pas un choix).
if ! grep -qs '^KEYMAP=.' /etc/vconsole.conf; then
  if [[ "$(langue_foyer)" == fr ]]; then km=fr; else km=us; fi
  info "Clavier de la console : $km"
  sudo localectl set-keymap "$km" 2>/dev/null || avertir "Impossible de régler le clavier de la console."
fi

# Extinction et redémarrage : on n'attend pas 90 s un programme qui traîne.
# Les applications ont 10 s pour se fermer proprement, puis elles sont arrêtées.
info "Extinction : 10 s maximum pour les programmes qui traînent"
for portee in system user; do
  ecrire_systeme "/etc/systemd/$portee.conf.d/foyer-arret.conf" <<'EOF' || true
# Géré par Foyer
[Manager]
DefaultTimeoutStopSec=10s
EOF
done
sudo systemctl daemon-reexec 2>/dev/null || true
