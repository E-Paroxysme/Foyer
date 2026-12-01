#!/usr/bin/env bash
# Foyer — installation complète depuis la clé USB d'Arch Linux : Arch (disque
# chiffré, Btrfs, GRUB) puis Foyer, avec l'installateur Atelier.
#
# Usage, démarré sur la clé d'installation Arch et connecté à Internet
# (câble : rien à faire ; Wi-Fi : iwctl, voir le README) :
#
#   bash <(curl -fsSL https://raw.githubusercontent.com/E-Paroxysme/Foyer/main/live.sh)
#
# Questions : disque à effacer, compte, mot de passe, chiffrement, nom de la
# machine, puis les choix de Foyer (logiciels, thème, démarrage, connexion).
# Rien n'est effacé avant la confirmation finale (taper le nom du disque).
# Arch est installé tout de suite ; Foyer s'installe tout seul à la première
# connexion après le redémarrage (il a besoin du système démarré).
set -euo pipefail

DEPOT="${FOYER_DEPOT:-https://github.com/E-Paroxysme/Foyer.git}"
BRANCHE="${FOYER_BRANCHE:-main}"
TMP=/tmp/foyer-live
CIBLE=/mnt

console=0
remettre_palette() { if ((console)); then printf '\e]R'; fi; }
rouge() { printf '\e[1;31m%s\e[0m\n' "$*"; }
bleu() { printf '\e[1;34m-> %s\e[0m\n' "$*"; }
erreur() { remettre_palette; rouge "Foyer : $*"; exit 1; }

[[ $EUID -eq 0 ]] || erreur "à lancer en root, depuis la clé d'installation Arch."
[[ -d /run/archiso ]] || erreur "ce script se lance depuis la clé d'installation Arch (pas depuis un système installé)."

# --- Langue et clavier (avant tout le reste : le clavier sert dès les questions) --
# LANGUE : fr ou en ; CLAVIER : disposition de la console et du bureau (fr, us,
# uk, de…) ; FUSEAU : fuseau horaire (deviné plus bas d'après la connexion).
LANGUE="${FOYER_LANGUE:-}"
if [[ -z "$LANGUE" ]]; then
  printf '\n  Foyer\n\n  1) Français\n  2) English\n\n  > '
  read -r c || c=1
  [[ "$c" == 2 ]] && LANGUE=en || LANGUE=fr
fi
if [[ "$LANGUE" == fr ]]; then CLAVIER_DEFAUT=fr; else CLAVIER_DEFAUT=us; fi
CLAVIER="${FOYER_CLAVIER:-}"
if [[ -z "$CLAVIER" ]]; then
  if [[ "$LANGUE" == fr ]]; then
    printf '\n  Clavier : fr (AZERTY), be-latin1, fr_CH, cf (Canada), us… [%s] > ' "$CLAVIER_DEFAUT"
  else
    printf '\n  Keyboard: us, uk, de, es, it, fr… [%s] > ' "$CLAVIER_DEFAUT"
  fi
  read -r CLAVIER || true
  CLAVIER="${CLAVIER:-$CLAVIER_DEFAUT}"
fi
loadkeys "$CLAVIER" 2>/dev/null || { CLAVIER="$CLAVIER_DEFAUT"; loadkeys "$CLAVIER" 2>/dev/null || true; }
# Disposition du bureau (XKB) correspondant à la console
case "$CLAVIER" in
  fr|fr-latin*) XKB=fr ;; be-latin1) XKB=be ;; fr_CH*) XKB=ch; XKB_VARIANTE=fr ;; cf) XKB=ca; XKB_VARIANTE=fr ;;
  uk) XKB=gb ;; de|de-latin1*) XKB=de ;; es) XKB=es ;; it) XKB=it ;; *) XKB="${CLAVIER%%-*}" ;;
esac
timedatectl set-ntp true 2>/dev/null || true

bleu "Vérification de la connexion Internet…"
ping -c1 -W5 archlinux.org >/dev/null 2>&1 || erreur "pas d'Internet. Câble, ou Wi-Fi : iwctl puis « station wlan0 connect NomDuReseau »."

bleu "Préparation de l'installateur (clés d'Arch, gum, git)…"
pacman -Sy --noconfirm --needed archlinux-keyring >/dev/null 2>&1 || true
pacman -S --noconfirm --needed gum jq git >/dev/null || erreur "installation de gum impossible."
rm -rf "$TMP"
git clone -q --depth 1 --branch "$BRANCHE" "$DEPOT" "$TMP" || erreur "téléchargement de Foyer impossible."

# --- Couleurs Atelier sur la console (fond crème, encre, orange) ---------------
if [[ "${TERM:-}" == linux ]]; then
  console=1
  printf '\e]P0d9d6cf\e]P1d94612\e]P22f7d3a\e]P38a6a05\e]P42b2a28\e]P5c2410c\e]P657534c\e]P71c1c1a'
  printf '\e]P8a9a49a\e]P9ff5a1f\e]PA3ccf4e\e]PBf2b705\e]PC2b2a28\e]PDff5a1f\e]PE6b6760\e]PF1c1c1a'
  clear
fi
annuler() { remettre_palette; clear; echo "Installation annulée : rien n'a été effacé."; exit 1; }
trap annuler INT

ACCENT=9 ENCRE=7 DISCRET=6
ETAPES=9   # 1-4 ici, 5-8 installateur de Foyer, 9 dernière vérification
titre() {  # titre <n> <texte>
  clear
  gum style --foreground "$DISCRET" --margin "1 2 0 2" "FOYER · INSTALLATION · ÉTAPE $1 / $ETAPES"
  gum style --foreground "$ENCRE" --bold --margin "0 2 1 2" "$2"
}
note() { gum style --foreground "$DISCRET" --margin "0 2" "$@"; }
alerte() { gum style --foreground "$ACCENT" --bold --margin "0 2" "$@"; }
saisir() { gum input --cursor.foreground "$ACCENT" --prompt.foreground "$ACCENT" --prompt "▸ " "$@"; }
oui_non() { gum confirm --prompt.foreground "$ENCRE" --selected.background "$ACCENT" --selected.foreground 0 \
  --unselected.background 8 --unselected.foreground "$ENCRE" "$@"; }

UEFI=0
[[ -d /sys/firmware/efi ]] && UEFI=1

# --- Accueil -------------------------------------------------------------------
clear
gum join --horizontal --align center \
  "$(gum style --foreground "$ENCRE" '  ┌──┬──────┬─┐ ' '  │  │  ██  │ │ ' '  │  └──────┘ │ ' '  │ ┌───────┐ │ ' '  │ │ FOYER │ │ ' '  │ └───────┘ │ ' '  └───────────┘ ')" \
  "$(gum style --margin "0 0 0 3" "$(gum join --vertical "$(gum style --foreground "$ENCRE" --bold '█▀▀ █▀█ █▄█ █▀▀ █▀█' '█▀  █▄█  █  ██▄ █▀▄')" "$(gum style --foreground "$DISCRET" "INSTALLATION COMPLÈTE")")")"
echo
cpu="$(sed -n 's/^model name\s*: //p' /proc/cpuinfo | head -1 | sed 's/(R)//g; s/(TM)//g; s/  */ /g')"
ram="$(awk '/MemTotal/ {printf "%.0f Go", $2/1048576}' /proc/meminfo)"
gpu="$(lspci 2>/dev/null | grep -Ei 'vga|3d' | sed 's/.*: //; s/Corporation //; s/ (rev.*//' | cut -c1-50 | paste -sd'\n')"
gum style --border rounded --border-foreground "$DISCRET" --foreground "$ENCRE" --padding "0 2" --margin "0 2" \
  "$(printf '%s\n%s · démarrage %s\n%s' "${cpu:-?}" "$ram" "$([[ $UEFI == 1 ]] && echo UEFI || echo BIOS)" "${gpu:-?}")"
echo
note "Quelques questions, puis Arch s'installe (10 à 20 minutes)." \
     "Après le redémarrage, Foyer s'installe tout seul à la première connexion." ""
alerte "Le disque choisi sera ENTIÈREMENT effacé. Sauvegarde d'abord tes fichiers."
echo
oui_non --affirmative "COMMENCER ▶" --negative "QUITTER" "Prêt ?" || annuler

# --- 1. Disque -------------------------------------------------------------------
# On écarte la clé d'installation elle-même.
cle="$(lsblk -no PKNAME "$(findmnt -no SOURCE /run/archiso/bootmnt 2>/dev/null)" 2>/dev/null | head -1 || true)"
mapfile -t lignes < <(lsblk -dpno NAME,SIZE,TYPE,MODEL -e 7,11 | awk -v cle="/dev/$cle" '$3=="disk" && $1!=cle && $1 !~ /zram/ {
  m=""; for (i=4;i<=NF;i++) m=m" "$i; printf "%-16s %8s %s\n", $1, $2, m }')
((${#lignes[@]})) || erreur "aucun disque trouvé (en dehors de la clé)."
titre 1 "Disque à effacer"
note "Le disque interne d'un portable s'appelle en général nvme0n1 (SSD) ou sda." \
     "Regarde la taille et le modèle : la clé USB ne doit PAS être choisie." ""
ligne="$(gum choose --header "" --cursor "▶ " --cursor.foreground "$ACCENT" --item.foreground "$ENCRE" "${lignes[@]}")" || annuler
DISQUE="${ligne%% *}"
TAILLE_GO="$(( $(lsblk -dbno SIZE "$DISQUE") / 1073741824 ))"
((TAILLE_GO >= 30)) || erreur "$DISQUE fait ${TAILLE_GO} Go : il en faut au moins 30 (60 conseillés)."

# --- 2. Compte --------------------------------------------------------------------
titre 2 "Ton compte"
while :; do
  UTIL="$(saisir --placeholder "identifiant (minuscules, sans espace), ex. alex")" || annuler
  [[ "$UTIL" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]] && [[ "$UTIL" != root ]] && break
  alerte "Identifiant : minuscules, chiffres, - ou _, sans espace ni accent."
done
NOM="$(saisir --placeholder "nom affiché, ex. Alex (facultatif)" --value "")" || annuler
while :; do
  MDP="$(saisir --password --placeholder "mot de passe")" || annuler
  MDP2="$(saisir --password --placeholder "mot de passe (encore une fois)")" || annuler
  [[ -n "$MDP" && "$MDP" == "$MDP2" ]] && break
  alerte "Les deux mots de passe sont différents (ou vides) : recommence."
done

# --- 3. Chiffrement ---------------------------------------------------------------
titre 3 "Chiffrement du disque"
note "Le disque est chiffré : sans la phrase secrète, personne ne peut lire tes" \
     "fichiers, même en démontant l'ordinateur. Elle est demandée à chaque démarrage" \
     "(clavier français). Si tu l'oublies, les données sont perdues." ""
if oui_non --affirmative "MÊME MOT DE PASSE" --negative "UNE AUTRE PHRASE" "Utiliser le mot de passe du compte ?"; then
  LUKS="$MDP"
else
  while :; do
    LUKS="$(saisir --password --placeholder "phrase de chiffrement")" || annuler
    LUKS2="$(saisir --password --placeholder "phrase de chiffrement (encore une fois)")" || annuler
    [[ ${#LUKS} -ge 6 && "$LUKS" == "$LUKS2" ]] && break
    alerte "Différentes, ou moins de 6 caractères : recommence."
  done
fi

# --- 4 à 7. Nom de la machine, puis les choix de Foyer ---------------------------
titre 4 "Nom de la machine"
note "Visible sur le réseau (partage, KDE Connect). Reste neutre." ""
while :; do
  HOTE="$(saisir --value "foyer" --placeholder "foyer")" || annuler
  [[ "$HOTE" =~ ^[a-zA-Z0-9][a-zA-Z0-9-]{0,62}$ ]] && break
  alerte "Lettres, chiffres et tirets seulement."
done

CHOIX=/tmp/foyer-choix
rm -rf "$CHOIX"; mkdir -p "$CHOIX"
HOME="$CHOIX" FOYER_DIR="$TMP" FOYER_LIVE=1 FOYER_ETAPE_DECALAGE=4 FOYER_ETAPES=$ETAPES \
  TERM="${TERM:-linux}" bash "$TMP/bin/foyer-installateur" || annuler
# (l'installateur de Foyer remet la palette d'origine s'il est annulé)

# --- Confirmation finale -----------------------------------------------------------
titre $ETAPES "Dernière vérification"
groupes="$(paste -sd' ' "$CHOIX/.config/foyer/groupes" 2>/dev/null || true)"
gum style --border rounded --border-foreground "$ACCENT" --foreground "$ENCRE" --padding "1 2" --margin "0 2" "$(printf \
'DISQUE EFFACÉ   %s (%s Go)\nCOMPTE          %s%s\nCHIFFREMENT     oui\nMACHINE         %s\nLOGICIELS       %s\nTHÈME           %s\nDÉMARRAGE       %s · CONNEXION %s' \
  "$DISQUE" "$TAILLE_GO" "$UTIL" "${NOM:+ ($NOM)}" "$HOTE" "${groupes:-aucun en plus}" \
  "$(jq -r '.base' "$CHOIX/.config/foyer/theme.json")" "$(cat "$CHOIX/.config/foyer/demarrage")" "$(cat "$CHOIX/.config/foyer/connexion")")"
echo
alerte "Tout ce qui est sur $DISQUE va être effacé. Pour confirmer, tape : $(basename "$DISQUE")"
conf="$(saisir --placeholder "$(basename "$DISQUE")")" || annuler
[[ "$conf" == "$(basename "$DISQUE")" ]] || erreur "nom différent : rien n'a été effacé."
trap - INT

# =============================== Installation =====================================
clear
remettre_palette
console=0
etape() { printf '\n\e[1;35m==> %s\e[0m\n' "$*"; }

etape "Préparation du disque $DISQUE"
umount -R "$CIBLE" 2>/dev/null || true
cryptsetup close cryptroot 2>/dev/null || true
swapoff -a 2>/dev/null || true
wipefs -af "$DISQUE" >/dev/null
sgdisk -Z "$DISQUE" >/dev/null
if ((UEFI)); then
  sgdisk -n1:0:+1G -t1:ef00 -c1:EFI -n2:0:0 -t2:8309 -c2:foyer "$DISQUE" >/dev/null
else
  sgdisk -n1:0:+1M -t1:ef02 -c1:bios -n2:0:+1G -t2:8300 -c2:boot -n3:0:0 -t3:8309 -c3:foyer "$DISQUE" >/dev/null
fi
partprobe "$DISQUE" 2>/dev/null || true
udevadm settle
mapfile -t parts < <(lsblk -lnpo NAME,TYPE "$DISQUE" | awk '$2=="part"{print $1}')
if ((UEFI)); then P_BOOT="${parts[0]}"; P_LUKS="${parts[1]}"; else P_BOOT="${parts[1]}"; P_LUKS="${parts[2]}"; fi

etape "Chiffrement (LUKS2)"
printf '%s' "$LUKS" | cryptsetup -q luksFormat --type luks2 "$P_LUKS" --key-file=-
printf '%s' "$LUKS" | cryptsetup open "$P_LUKS" cryptroot --key-file=-

etape "Système de fichiers Btrfs (instantanés possibles)"
if ((UEFI)); then mkfs.fat -F32 -n EFI "$P_BOOT" >/dev/null; else mkfs.ext4 -qF -L boot "$P_BOOT"; fi
mkfs.btrfs -qf -L foyer /dev/mapper/cryptroot
mount /dev/mapper/cryptroot "$CIBLE"
for sv in @ @home @log @pkg @.snapshots; do btrfs -q subvolume create "$CIBLE/$sv"; done
umount "$CIBLE"
opts="compress=zstd,noatime"
mount -o "subvol=@,$opts" /dev/mapper/cryptroot "$CIBLE"
mkdir -p "$CIBLE"/{boot,home,var/log,var/cache/pacman/pkg,.snapshots}
mount -o "subvol=@home,$opts" /dev/mapper/cryptroot "$CIBLE/home"
mount -o "subvol=@log,$opts" /dev/mapper/cryptroot "$CIBLE/var/log"
mount -o "subvol=@pkg,$opts" /dev/mapper/cryptroot "$CIBLE/var/cache/pacman/pkg"
mount -o "subvol=@.snapshots,$opts" /dev/mapper/cryptroot "$CIBLE/.snapshots"
mount "$P_BOOT" "$CIBLE/boot"

etape "Installation d'Arch Linux (téléchargement, quelques minutes)"
paquets=(base linux linux-firmware sof-firmware btrfs-progs grub networkmanager sudo nano git curl jq gum
         man-db bash-completion wireless-regdb)
((UEFI)) && paquets+=(efibootmgr)
grep -q GenuineIntel /proc/cpuinfo && paquets+=(intel-ucode)
grep -q AuthenticAMD /proc/cpuinfo && paquets+=(amd-ucode)
pacstrap -K "$CIBLE" "${paquets[@]}"
genfstab -U "$CIBLE" >>"$CIBLE/etc/fstab"

etape "Langue, clavier, heure, nom de la machine"
# Fuseau horaire deviné d'après l'adresse de la connexion (sinon Paris ou UTC)
FUSEAU="${FOYER_FUSEAU:-$(curl -fsS -m 5 https://ipapi.co/timezone 2>/dev/null || true)}"
[[ -n "$FUSEAU" && -f "/usr/share/zoneinfo/$FUSEAU" ]] || { [[ "$LANGUE" == fr ]] && FUSEAU=Europe/Paris || FUSEAU=UTC; }
ln -sf "/usr/share/zoneinfo/$FUSEAU" "$CIBLE/etc/localtime"
arch-chroot "$CIBLE" hwclock --systohc
sed -i 's/^#\(fr_FR.UTF-8 UTF-8\)/\1/; s/^#\(en_US.UTF-8 UTF-8\)/\1/; s/^#\(en_GB.UTF-8 UTF-8\)/\1/' "$CIBLE/etc/locale.gen"
arch-chroot "$CIBLE" locale-gen >/dev/null
if [[ "$LANGUE" == fr ]]; then echo "LANG=fr_FR.UTF-8" >"$CIBLE/etc/locale.conf"; else echo "LANG=en_US.UTF-8" >"$CIBLE/etc/locale.conf"; fi
echo "KEYMAP=$CLAVIER" >"$CIBLE/etc/vconsole.conf"
mkdir -p "$CIBLE/etc/X11/xorg.conf.d"
printf 'Section "InputClass"\n  Identifier "system-keyboard"\n  MatchIsKeyboard "on"\n  Option "XkbLayout" "%s"\n  Option "XkbVariant" "%s"\nEndSection\n' \
  "$XKB" "${XKB_VARIANTE:-}" >"$CIBLE/etc/X11/xorg.conf.d/00-keyboard.conf"
echo "$HOTE" >"$CIBLE/etc/hostname"
printf '127.0.0.1 localhost\n::1 localhost\n127.0.1.1 %s.localdomain %s\n' "$HOTE" "$HOTE" >"$CIBLE/etc/hosts"

etape "Démarrage : déverrouillage du disque avec ton clavier"
sed -i 's/^HOOKS=.*/HOOKS=(base systemd autodetect microcode modconf kms keyboard sd-vconsole block sd-encrypt filesystems fsck)/' "$CIBLE/etc/mkinitcpio.conf"
arch-chroot "$CIBLE" mkinitcpio -P
uuid="$(blkid -s UUID -o value "$P_LUKS")"
sed -i "s|^GRUB_CMDLINE_LINUX=.*|GRUB_CMDLINE_LINUX=\"rd.luks.name=$uuid=cryptroot root=/dev/mapper/cryptroot rootflags=subvol=@\"|" "$CIBLE/etc/default/grub"
sed -i 's|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT="loglevel=3 quiet"|' "$CIBLE/etc/default/grub"
if ((UEFI)); then
  arch-chroot "$CIBLE" grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=Foyer
  # Copie de secours au chemin par défaut : certains BIOS (dont Asus) oublient l'entrée.
  arch-chroot "$CIBLE" grub-install --target=x86_64-efi --efi-directory=/boot --removable >/dev/null 2>&1 || true
else
  arch-chroot "$CIBLE" grub-install --target=i386-pc "$DISQUE"
fi
arch-chroot "$CIBLE" grub-mkconfig -o /boot/grub/grub.cfg

etape "Compte $UTIL"
arch-chroot "$CIBLE" useradd -m -G wheel -s /bin/bash ${NOM:+-c "$NOM"} "$UTIL"
printf '%s:%s\n' "$UTIL" "$MDP" | arch-chroot "$CIBLE" chpasswd
echo '%wheel ALL=(ALL:ALL) ALL' >"$CIBLE/etc/sudoers.d/10-wheel"
chmod 440 "$CIBLE/etc/sudoers.d/10-wheel"
arch-chroot "$CIBLE" passwd -l root >/dev/null
arch-chroot "$CIBLE" systemctl enable NetworkManager systemd-timesyncd >/dev/null 2>&1

etape "Réseau Wi-Fi recopié (pour la première connexion)"
for f in /var/lib/iwd/*.psk; do
  [[ -f "$f" ]] || continue
  ssid="$(basename "$f" .psk)"
  # iwd écrit les noms avec caractères spéciaux en hexadécimal : « =4d6f6e… »
  [[ "$ssid" == =* ]] && ssid="$(python3 -c 'import sys;print(bytes.fromhex(sys.argv[1]).decode())' "${ssid#=}")"
  psk="$(sed -n 's/^Passphrase=//p' "$f" | head -1)"
  [[ -n "$psk" ]] || psk="$(sed -n 's/^PreSharedKey=//p' "$f" | head -1)"
  [[ -n "$psk" ]] || continue
  nm="$CIBLE/etc/NetworkManager/system-connections/foyer-wifi-$(tr -cd '[:alnum:]' <<<"$ssid").nmconnection"
  printf '[connection]\nid=%s\ntype=wifi\nautoconnect=true\n\n[wifi]\nmode=infrastructure\nssid=%s\n\n[wifi-security]\nkey-mgmt=wpa-psk\npsk=%s\n\n[ipv4]\nmethod=auto\n\n[ipv6]\nmethod=auto\n' \
    "$ssid" "$ssid" "$psk" >"$nm"
  chmod 600 "$nm"
  echo "   $ssid"
done

etape "Foyer : préparé pour s'installer à la première connexion"
H="$CIBLE/home/$UTIL"
mkdir -p "$H/.local/share" "$H/.config"
git clone -q --branch "$BRANCHE" "$DEPOT" "$H/.local/share/foyer" || cp -a "$TMP" "$H/.local/share/foyer"
cp -a "$CHOIX/.config/foyer" "$H/.config/foyer"
echo "$LANGUE" >"$H/.config/foyer/langue"
touch "$H/.config/foyer/installer-au-demarrage"
cat >>"$H/.bash_profile" <<'EOF'

# foyer: première installation — une seule fois, à la première connexion sur tty1
if [ "$(tty)" = /dev/tty1 ] && [ -f "$HOME/.config/foyer/installer-au-demarrage" ]; then
  rm -f "$HOME/.config/foyer/installer-au-demarrage"
  echo "Foyer : attente du réseau…"
  for _ in $(seq 30); do ping -c1 -W1 archlinux.org >/dev/null 2>&1 && break; sleep 1; done
  FOYER_CHOIX_FAITS=1 bash "$HOME/.local/share/foyer/install.sh" \
    || echo "L'installation de Foyer s'est arrêtée. Relance : bash ~/.local/share/foyer/install.sh"
fi
EOF
arch-chroot "$CIBLE" chown -R "$UTIL:$UTIL" "/home/$UTIL"

etape "Fin"
sync
umount -R "$CIBLE"
cryptsetup close cryptroot
printf '\n\e[1;32mArch est installé.\e[0m Retire la clé, puis redémarre.\n'
printf 'Au démarrage : phrase de chiffrement, puis connexion avec « %s ».\n' "$UTIL"
printf 'Foyer s'"'"'installera alors tout seul (15 à 60 minutes), puis proposera de redémarrer.\n\n'
if gum confirm --affirmative "REDÉMARRER" --negative "PLUS TARD" "Redémarrer maintenant ? (retire la clé)"; then
  reboot
fi
