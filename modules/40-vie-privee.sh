#!/usr/bin/env bash
# Réglages de vie privée appliqués par défaut.
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"

pacman_installer ufw

# --- Pare-feu : tout bloquer en entrée, tout autoriser en sortie -----------
info "Pare-feu (ufw) : entrées bloquées par défaut"
# Après une mise à jour du noyau, le pare-feu ne peut plus se régler avant le
# redémarrage (modules du noyau en cours d'exécution supprimés) : on prévient et
# on continue, plutôt que d'arrêter toute la mise à jour.
pare_feu=1
if [[ ! -d "/usr/lib/modules/$(uname -r)" ]]; then
  avertir "Le noyau a été mis à jour : pare-feu réglé au prochain « foyer update », après redémarrage."
  pare_feu=0
elif ! sudo ufw default deny incoming >/dev/null 2>&1; then
  avertir "Le pare-feu (ufw) n'a pas pu être réglé ; détails : sudo ufw default deny incoming"
  pare_feu=0
fi
if [[ "$pare_feu" == 1 ]]; then
sudo ufw default allow outgoing >/dev/null
# KDE Connect (téléphone) : ports ouverts seulement pour les réseaux locaux privés.
for reseau in 192.168.0.0/16 10.0.0.0/8 172.16.0.0/12; do
  for proto in tcp udp; do
    sudo ufw allow from "$reseau" to any port 1714:1764 proto "$proto" comment "KDE Connect" >/dev/null 2>&1 || true
    # LocalSend (envoi de fichiers entre appareils du même réseau)
    sudo ufw allow from "$reseau" to any port 53317 proto "$proto" comment "LocalSend" >/dev/null 2>&1 || true
  done
done
sudo ufw --force enable >/dev/null || avertir "Le pare-feu (ufw) n'a pas pu être activé."
activer_service ufw
fi

# --- Réseaux de confiance ---------------------------------------------------
# Sur les réseaux déclarés de confiance (Réglages › Confidentialité : le Wi-Fi
# de la maison), les appareils du réseau local peuvent joindre ce PC (Sonos,
# Chromecast, DLNA). Partout ailleurs, rien n'entre. NetworkManager relance le
# script à chaque connexion ; il doit appartenir à root et ne pas être modifiable
# par d'autres, sinon NetworkManager l'ignore.
info "Réseaux de confiance (appareils du réseau local, sur les réseaux choisis)"
sudo install -d -m 755 /etc/foyer
[[ -f /etc/foyer/reseaux-confiance ]] || sudo install -m 644 /dev/null /etc/foyer/reseaux-confiance
sudo install -o root -g root -m 755 "$FOYER_DIR/defaults/systeme/reseaux-confiance" /etc/NetworkManager/dispatcher.d/50-foyer-confiance
activer_service NetworkManager-dispatcher.service
[[ "$pare_feu" == 1 ]] && { sudo /etc/NetworkManager/dispatcher.d/50-foyer-confiance appliquer || true; }

# --- DNS chiffré (DNS-over-TLS vers Quad9) ----------------------------------
# Trois modes (Réglages › Confidentialité, ou ~/.config/foyer/dns) :
#   souple  (par défaut) chiffré quand le réseau le permet, sinon en clair vers
#           Quad9 : ne coupe jamais Internet (port 853 bloqué, VM, box…) ;
#   strict  toujours chiffré : plus rien ne marche si le réseau bloque le port 853 ;
#   reseau  DNS donné par le réseau (Wi-Fi d'hôtel ou de gare à page de connexion).
mode_dns="$(sed -n '1p' "$FOYER_CONFIG/foyer/dns" 2>/dev/null | tr -d '[:space:]' || true)"
case "$mode_dns" in strict|reseau) ;; *) mode_dns=souple ;; esac
activer_service systemd-resolved
if [[ "$mode_dns" == reseau ]]; then
  info "DNS : celui du réseau (choix de l'utilisateur)"
  sudo rm -f /etc/systemd/resolved.conf.d/foyer-dns.conf
else
  info "DNS chiffré (Quad9, mode $mode_dns)"
  tls=opportunistic
  [[ "$mode_dns" == strict ]] && tls=yes
  ecrire_systeme /etc/systemd/resolved.conf.d/foyer-dns.conf <<EOF || true
# Géré par Foyer (mode $mode_dns). Changer : Réglages › Confidentialité
[Resolve]
DNS=9.9.9.9#dns.quad9.net 149.112.112.112#dns.quad9.net 2620:fe::fe#dns.quad9.net 2620:fe::9#dns.quad9.net
FallbackDNS=
DNSOverTLS=$tls
Domains=~.
EOF
fi
sudo systemctl restart systemd-resolved || true
# Si Quad9 ne répond pas sur ce réseau (il impose son propre DNS), on passe sur
# le DNS du réseau : sinon la suite de l'installation n'aurait plus Internet.
if [[ "$mode_dns" != reseau ]]; then
  sleep 2
  if ! timeout 8 resolvectl query archlinux.org >/dev/null 2>&1 && ! timeout 8 resolvectl query archlinux.org >/dev/null 2>&1; then
    avertir "Ce réseau bloque Quad9 : DNS du réseau utilisé (Réglages › Confidentialité pour changer)."
    mkdir -p "$FOYER_CONFIG/foyer" && echo reseau >"$FOYER_CONFIG/foyer/dns"
    sudo rm -f /etc/systemd/resolved.conf.d/foyer-dns.conf
    sudo systemctl restart systemd-resolved || true
    sudo systemctl restart NetworkManager 2>/dev/null || true
    sleep 4
  fi
fi
# Seulement si systemd-resolved tourne vraiment : un lien vers un fichier
# absent couperait le DNS (et dans un conteneur, /etc/resolv.conf est imposé).
if [[ -e /run/systemd/resolve/stub-resolv.conf ]]; then
  sudo ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
else
  avertir "systemd-resolved ne tourne pas : /etc/resolv.conf laissé tel quel."
fi

# --- Adresse MAC aléatoire --------------------------------------------------
# Une adresse différente par réseau et par démarrage : les réseaux publics ne
# peuvent pas suivre la machine d'un lieu à l'autre.
info "Adresse MAC aléatoire (Wi-Fi et Ethernet)"
ecrire_systeme /etc/NetworkManager/conf.d/foyer-confidentialite.conf <<'EOF' || true
# Géré par Foyer
[main]
dns=systemd-resolved

[device]
wifi.scan-rand-mac-address=yes

[connection]
wifi.cloned-mac-address=stable
ethernet.cloned-mac-address=stable
connection.stable-id=${CONNECTION}/${BOOT}
EOF

# --- Annonce de la machine sur le réseau local ------------------------------
if systemctl list-unit-files avahi-daemon.service >/dev/null 2>&1; then
  info "Avahi désactivé (n'annonce plus la machine sur le réseau local)"
  sudo systemctl disable --now avahi-daemon.service avahi-daemon.socket >/dev/null 2>&1 || true
fi

# --- Bluetooth éteint au démarrage ------------------------------------------
if [[ -f /etc/bluetooth/main.conf ]]; then
  info "Bluetooth éteint au démarrage (allumage à la demande)"
  if grep -q '^#\?AutoEnable' /etc/bluetooth/main.conf; then
    sudo sed -i 's/^#\?AutoEnable.*/AutoEnable=false/' /etc/bluetooth/main.conf
  else
    printf '\n[Policy]\nAutoEnable=false\n' | sudo tee -a /etc/bluetooth/main.conf >/dev/null
  fi
fi

# --- Télémétrie de VS Code --------------------------------------------------
info "Télémétrie de VS Code désactivée"
vscode="$FOYER_CONFIG/Code/User/settings.json"
mkdir -p "$(dirname "$vscode")"
if [[ ! -f "$vscode" ]]; then
  cat >"$vscode" <<'EOF'
{
  "telemetry.telemetryLevel": "off",
  "workbench.enableExperiments": false,
  "update.mode": "none"
}
EOF
elif ! grep -q '"telemetry.telemetryLevel"' "$vscode"; then
  avertir "settings.json de VS Code existe déjà : ajoute toi-même \"telemetry.telemetryLevel\": \"off\""
fi

# --- Journal système limité --------------------------------------------------
info "Journal système limité à 200 Mo"
ecrire_systeme /etc/systemd/journald.conf.d/foyer.conf <<'EOF' || true
# Géré par Foyer
[Journal]
SystemMaxUse=200M
EOF

# --- Firefox : sans télémétrie ni études, lecture protégée permise -----------
# Politiques d'entreprise (s'appliquent à tous les profils). Netflix, Disney+…
# marchent dans Firefox ; LibreWolf reste le navigateur par défaut, plus strict.
info "Firefox : télémétrie, études et Pocket désactivés"
ecrire_systeme /etc/firefox/policies/policies.json <<'EOF' || true
{
  "policies": {
    "DisableTelemetry": true,
    "DisableFirefoxStudies": true,
    "DisablePocket": true,
    "DontCheckDefaultBrowser": true,
    "EncryptedMediaExtensions": { "Enabled": true },
    "FirefoxHome": { "SponsoredTopSites": false, "SponsoredPocket": false, "Pocket": false },
    "FirefoxSuggest": { "SponsoredSuggestions": false, "ImproveSuggest": false },
    "UserMessaging": { "ExtensionRecommendations": false, "FeatureRecommendations": false, "SkipOnboarding": true },
    "Preferences": {
      "browser.tabs.inTitlebar": { "Value": 0, "Status": "user" },
      "intl.locale.requested": { "Value": "fr", "Status": "default" }
    }
  }
}
EOF
