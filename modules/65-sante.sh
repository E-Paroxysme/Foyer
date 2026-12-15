#!/usr/bin/env bash
# Santé de la machine :
# - micrologiciels (fwupd) : BIOS/UEFI, SSD, etc., quand le fabricant les publie
#   sur LVFS ; proposés pendant « foyer update » (redémarrage nécessaire) ;
# - disques (smartd) : notification si un disque montre un signe de faiblesse ;
# - mémoire pleine (earlyoom) : un programme est fermé avant que l'ordinateur ne
#   se fige, et une notification dit lequel et pourquoi (foyer-memoire).
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"

# ------------------------------ Micrologiciels -------------------------------
info "Micrologiciels : fwupd"
pacman -Q fwupd >/dev/null 2>&1 || pacman_installer fwupd
[[ -d /sys/firmware/efi ]] && { pacman -Q fwupd-efi >/dev/null 2>&1 || pacman_installer fwupd-efi; }
activer_service fwupd-refresh.timer

# Secure Boot actif ? (la liste de révocation « UEFI dbx » ne sert qu'avec lui)
secure_boot() {
  local v
  v="$(od -An -t u1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>/dev/null | awk '{print $NF}')"
  [[ "$v" == 1 ]]
}

# Une mise à jour déjà refusée (« PLUS TARD ») n'est plus proposée : une ligne
# la rappelle, « fwupdmgr update » l'installe quand tu veux.
refuses="$FOYER_ETAT/micrologiciels-refuses"
if command -v fwupdmgr >/dev/null; then
  fwupdmgr refresh >/dev/null 2>&1 || true
  maj="$(fwupdmgr get-updates --json 2>/dev/null | python3 -c '
import json, sys
try:
    d = json.load(sys.stdin)
except ValueError:
    sys.exit(0)
for a in d.get("Devices", []):
    for r in a.get("Releases", [])[:1]:
        print(a.get("Name", "?") + " : " + a.get("Version", "?") + " → " + r.get("Version", "?"))
' 2>/dev/null || true)"
  nouvelles="" anciennes="" ignorees=""
  while IFS= read -r ligne; do
    [[ -z "$ligne" ]] && continue
    if [[ "$ligne" == "UEFI dbx"* ]] && ! secure_boot; then
      ignorees+="$ligne"$'\n'
    elif grep -qxF "$ligne" "$refuses" 2>/dev/null; then
      anciennes+="$ligne"$'\n'
    else
      nouvelles+="$ligne"$'\n'
    fi
  done <<<"$maj"
  [[ -n "$ignorees" ]] && info "Liste de révocation UEFI (dbx) ignorée : Secure Boot est désactivé, elle ne sert à rien ici"
  [[ -n "$anciennes" ]] && info "Micrologiciel(s) en attente, déjà proposé(s) : $(tr '\n' ';' <<<"${anciennes%$'\n'}" | sed 's/;/ ; /g') — « fwupdmgr update » pour installer"
  if [[ -n "$nouvelles" ]]; then
    info "Nouvelles mises à jour de micrologiciel :"
    sed '/^$/d; s/^/      /' <<<"$nouvelles"
    if [[ -t 0 ]] && command -v gum >/dev/null \
       && gum confirm --default=false --affirmative "INSTALLER" --negative "PLUS TARD" \
            "Installer ces micrologiciels ? (portable branché sur secteur ; l'installation se termine au redémarrage)"; then
      sudo fwupdmgr update -y --no-reboot-check \
        && avertir "Micrologiciel prêt : redémarre (sur secteur) pour terminer. Le PC peut redémarrer deux fois." \
        || avertir "Installation du micrologiciel impossible : voir « fwupdmgr update »."
    else
      printf '%s' "$nouvelles" >>"$refuses"
      info "Plus tard : ne sera plus proposé ; « fwupdmgr update » pour l'installer"
    fi
  elif [[ -z "$maj" ]]; then
    info "Micrologiciels à jour (ou non publiés par le fabricant sur LVFS)"
  fi
fi

# --------------------------------- Disques -----------------------------------
info "Disques : surveillance (smartd)"
pacman -Q smartmontools >/dev/null 2>&1 || pacman_installer smartmontools
sudo install -d -m 755 /usr/local/lib/foyer
sudo install -m 755 "$FOYER_DIR/defaults/systeme/alerte-disque" /usr/local/lib/foyer/alerte-disque
if sudo smartctl --scan 2>/dev/null | grep -q '^/dev'; then
  if ecrire_systeme /etc/smartd.conf <<'CONF'
# Géré par Foyer : tous les disques, autotest court chaque jour à midi et long le
# dimanche à 13 h (si l'ordinateur est allumé) ; un problème → notification.
DEVICESCAN -a -n standby,q -s (S/../.././12|L/../../7/13) -m root -M exec /usr/local/lib/foyer/alerte-disque
CONF
  then
    sudo systemctl restart smartd.service 2>/dev/null || true
  fi
  activer_service smartd.service
  sudo systemctl start smartd.service 2>/dev/null || true
else
  info "Aucun disque compatible SMART (machine virtuelle ?) : surveillance inutile ici"
fi

# --------------------------------- Mémoire -----------------------------------
# Swap compressé en RAM (zram) : une marge avant que la mémoire soit pleine,
# sans écrire sur le SSD. zram-generator est installé (paquets/base.txt) mais
# ne fait rien sans ce fichier. Moitié de la RAM au plus, 8 Go au plus.
# swappiness élevée : avec zram, envoyer tôt en swap compressé est rentable
# (réglage recommandé par le wiki Arch pour zram).
info "Swap compressé en RAM (zram)"
if ecrire_systeme /etc/systemd/zram-generator.conf <<'CONF'
# Géré par Foyer (modules/65-sante.sh)
[zram0]
zram-size = min(ram / 2, 8192)
compression-algorithm = zstd
CONF
then
  sudo systemctl daemon-reload 2>/dev/null || true
  sudo systemctl start systemd-zram-setup@zram0.service 2>/dev/null || true
fi
if ecrire_systeme /etc/sysctl.d/99-foyer-zram.conf <<'CONF'
# Géré par Foyer (modules/65-sante.sh) : réglages pour un swap en zram
vm.swappiness = 180
vm.watermark_boost_factor = 0
vm.watermark_scale_factor = 125
vm.page-cluster = 0
CONF
then
  sudo sysctl -q --system 2>/dev/null || true
fi

info "Mémoire pleine : earlyoom ferme un programme avant que tout ne se fige"
pacman -Q earlyoom >/dev/null 2>&1 || pacman_installer earlyoom
# Jamais le bureau lui-même (compositeur, hub, son, session) ; d'abord les onglets.
if ecrire_systeme /etc/systemd/system/earlyoom.service.d/foyer.conf <<'CONF'
# Géré par Foyer
[Service]
ExecStart=
ExecStart=/usr/bin/earlyoom -r 3600 --avoid "^(Hyprland|Xwayland|qs|quickshell|uwsm|systemd|systemd-.*|greetd|cage|pipewire|pipewire-pulse|wireplumber|dbus-broker.*|dbus-daemon|sshd)$$" --prefer "^(Web Content|Isolated Web Co|chrome|chromium|electron)$$"
CONF
then
  sudo systemctl daemon-reload 2>/dev/null || true
  sudo systemctl restart earlyoom.service 2>/dev/null || true
fi
activer_service earlyoom.service
sudo systemctl start earlyoom.service 2>/dev/null || true
# La notification lit le journal du système : groupe wheel (déjà là si sudo)
# sinon systemd-journal (pris en compte à la prochaine connexion).
if ! id -nG | grep -Eqw 'wheel|adm|systemd-journal'; then
  sudo usermod -aG systemd-journal "$USER" || true
fi
deposer "$FOYER_DIR/defaults/systemd/foyer-memoire.service" "$FOYER_CONFIG/systemd/user/foyer-memoire.service"
if systemctl --user daemon-reload 2>/dev/null; then
  systemctl --user enable foyer-memoire.service >/dev/null 2>&1 || avertir "Veille mémoire non activée."
  systemctl --user restart foyer-memoire.service >/dev/null 2>&1 || true
fi
