#!/usr/bin/env bash
# Écran de connexion graphique (greetd + greeter Foyer) et écran de démarrage
# animé (Plymouth). Les deux sont FACULTATIFS : ils touchent au démarrage, donc
# rien ne change tant qu'on ne les a pas demandés.
#   foyer connexion graphique | directe | console   (fichier ~/.config/foyer/connexion)
#   « directe » : disque chiffré, la phrase tapée au démarrage suffit ; la session
#   s'ouvre sans écran de connexion (une seule fois par démarrage : après une
#   déconnexion, l'écran de connexion revient).
#   foyer demarrage anime | texte           (fichier ~/.config/foyer/demarrage)
# Sans choix, ce module ne fait rien.
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"

choix() { sed -n '1p' "$FOYER_CONFIG/foyer/$1" 2>/dev/null | tr -d '[:space:]' || true; }
CONNEXION="$(choix connexion)"
DEMARRAGE="$(choix demarrage)"
mkdir -p "$FOYER_ETAT"

if [[ -z "$CONNEXION" && -z "$DEMARRAGE" ]]; then
  info "Écran de connexion et de démarrage : réglages d'origine (rien à faire)"
  exit 0
fi

# ============================ Écran de connexion ==============================
# Le disque système est-il chiffré ? (sinon, l'ouverture directe laisserait le
# PC ouvert à quiconque l'allume)
disque_chiffre() {
  local src
  src="$(findmnt -no SOURCE / 2>/dev/null | sed 's/\[.*//')"
  [[ -n "$src" ]] && lsblk -no TYPE -s "$src" 2>/dev/null | grep -qx crypt
}

if [[ "$CONNEXION" == directe ]] && ! disque_chiffre; then
  avertir "Ouverture directe refusée : le disque n'est pas chiffré, n'importe qui pourrait ouvrir ta session. Écran de connexion gardé."
  CONNEXION=graphique
  OUVERTURE_REFUSEE=1
fi

case "$CONNEXION" in
  graphique|directe)
    info "Écran de connexion Foyer (greetd), avec écran texte de secours (tuigreet)"
    pacman_installer greetd greetd-tuigreet cage
    sudo install -d -m 755 /usr/share/foyer/greeter /usr/share/fonts/foyer
    sudo install -m 644 "$FOYER_DIR/defaults/greeter/shell.qml" /usr/share/foyer/greeter/shell.qml
    sudo install -m 644 "$FOYER_DIR/defaults/quickshell/foyer/Allumage.qml" "$FOYER_DIR/defaults/quickshell/foyer/logo-demarrage.png" /usr/share/foyer/greeter/
    sudo install -m 755 "$FOYER_DIR/defaults/greeter/foyer-greeter" /usr/local/bin/foyer-greeter
    # Police des afficheurs, lisible par l'utilisateur « greeter »
    sudo install -m 644 "$FOYER_DIR"/defaults/polices/*.ttf /usr/share/fonts/foyer/ 2>/dev/null || true
    sudo fc-cache -q /usr/share/fonts/foyer 2>/dev/null || true
    # Compte proposé : celui qui installe Foyer (identifiant, puis nom affiché)
    nom="$(getent passwd "$USER" | cut -d: -f5 | cut -d, -f1)"
    printf '%s\n%s\n' "$USER" "${nom:-$USER}" | sudo tee /usr/share/foyer/greeter/utilisateur >/dev/null
    # Langue et clavier de l'écran de connexion : ceux du compte (le greeter ne
    # peut pas lire ~/.config). Le clavier compte : c'est avec lui qu'on tape le mot de passe.
    langue_foyer | sudo tee /usr/share/foyer/greeter/langue >/dev/null
    clavier="$(jq -r '(.entrees.dispositions // [])[0] | "\(.code // "")\t\(.variante // "")"' "$FOYER_CONFIG/foyer/reglages.json" 2>/dev/null || true)"
    [[ -n "${clavier%%$'\t'*}" ]] || clavier="$(python3 -c 'import runpy,sys; d=runpy.run_path(sys.argv[1])["disposition_systeme"]()[0]; print(d["code"]+"\t"+d["variante"])' "$FOYER_DIR/bin/foyer-reglages" 2>/dev/null || echo fr)"
    printf '%s\n' "$clavier" | sudo tee /usr/share/foyer/greeter/clavier >/dev/null
    # Ouverture directe : greetd lance la session de l'utilisateur une fois, au
    # démarrage (initial_session). Si elle échoue ou à la déconnexion, c'est
    # l'écran de connexion habituel (default_session) qui s'affiche : pas de boucle.
    directe=""
    if [[ "$CONNEXION" == directe ]]; then
      info "Ouverture directe : après la phrase de chiffrement, le bureau s'ouvre sans écran de connexion"
      directe="$(printf '\n[initial_session]\ncommand = "env UWSM_SILENT_START=1 uwsm start hyprland-uwsm.desktop"\nuser = "%s"\n' "$USER")"
    fi
    ecrire_systeme /etc/greetd/config.toml <<EOF || true
# Géré par Foyer (foyer connexion $CONNEXION). Revenir à la console : foyer connexion console
[terminal]
vt = 1

[default_session]
command = "/usr/local/bin/foyer-greeter"
user = "greeter"
$directe
EOF
    if ! systemctl is-enabled --quiet greetd 2>/dev/null; then
      if sudo systemctl enable greetd >/dev/null 2>&1; then
        echo greetd >"$FOYER_ETAT/connexion-activee"
        info "Écran de connexion activé : il apparaîtra au prochain démarrage."
        info "En cas de souci : Ctrl+Alt+F2, se connecter, puis : foyer connexion console"
      else
        avertir "greetd n'a pas pu être activé (un autre gestionnaire de connexion est peut-être déjà en place)."
      fi
    fi
    ;;
  console)
    if [[ -f "$FOYER_ETAT/connexion-activee" ]]; then
      info "Retour à la connexion en console (terminal 1, puis Hyprland)"
      sudo systemctl disable greetd >/dev/null 2>&1 || true
      rm -f "$FOYER_ETAT/connexion-activee"
      info "Pris en compte au prochain démarrage."
    fi
    ;;
  "") ;;
  *) avertir "Choix inconnu dans ~/.config/foyer/connexion : $CONNEXION (graphique, directe ou console)" ;;
esac

# ============================ Écran de démarrage ==============================
# Paramètres du noyau : systemd-boot (entrées et /etc/kernel/cmdline) ou GRUB.
modifier_parametres() {  # modifier_parametres ajouter|retirer mot
  local action="$1" mot="$2" f fait=0
  # La partition EFI est souvent illisible sans sudo (dmask=0077) : liste via sudo.
  while read -r f; do
    [[ -n "$f" ]] || continue
    if [[ "$action" == ajouter ]]; then
      sudo grep -qE "^options.*(^| )$mot( |$)" "$f" || sudo sed -i -E "s/^(options.*)$/\1 $mot/" "$f"
    else
      sudo sed -i -E "/^options/ s/ $mot( |$)/\1/" "$f"
    fi
    fait=1
  done < <(sudo find /boot/loader/entries /efi/loader/entries /boot/efi/loader/entries -maxdepth 1 -name '*.conf' 2>/dev/null)
  if [[ -f /etc/kernel/cmdline ]]; then
    if [[ "$action" == ajouter ]]; then
      grep -qE "(^| )$mot( |$)" /etc/kernel/cmdline || sudo sed -i -E "1 s/$/ $mot/" /etc/kernel/cmdline
    else
      sudo sed -i -E "1 s/(^| )$mot( |$)/\2/" /etc/kernel/cmdline
    fi
    fait=1
  fi
  if [[ -f /etc/default/grub ]] && pacman -Q grub >/dev/null 2>&1; then
    if [[ "$action" == ajouter ]]; then
      grep -qE "^GRUB_CMDLINE_LINUX_DEFAULT=\".*\b$mot\b" /etc/default/grub \
        || sudo sed -i -E "s/^(GRUB_CMDLINE_LINUX_DEFAULT=\"[^\"]*)\"/\1 $mot\"/" /etc/default/grub
    else
      sudo sed -i -E "/^GRUB_CMDLINE_LINUX_DEFAULT=/ s/ ?\b$mot\b//" /etc/default/grub
    fi
    echo grub >"$FOYER_ETAT/.grub-a-regenerer"
    fait=1
  fi
  [[ "$fait" == 1 ]]
}
# Reconstruit la config de GRUB puis les images de démarrage (initramfs).
# C'est l'étape la plus délicate de Foyer : une image incomplète empêche de
# démarrer (« VFS: Unable to mount root fs »). Donc :
#  - place libre dans /boot vérifiée avant ;
#  - images actuelles copiées dans /var/lib/foyer/demarrage-avant ;
#  - après mkinitcpio, chaque image est relue ; si l'une est illisible, les
#    copies sont remises et un message dit de ne pas redémarrer ;
#  - grub.cfg doit garder une ligne « initrd » par noyau, sinon 10_linux est
#    remis comme avant et la config refaite.
#   regenerer          GRUB (si demandé) + images
#   regenerer grub     GRUB seulement (paramètres, menu, messages)
regenerer() {
  local f
  if [[ -f "$FOYER_ETAT/.grub-a-regenerer" ]]; then
    if sudo grub-mkconfig -o /boot/grub/grub.cfg >>"$FOYER_ETAT/journal.log" 2>&1; then
      if [[ "$(sudo grep -c '^[[:space:]]*linux[[:space:]]' /boot/grub/grub.cfg)" -gt "$(sudo grep -c '^[[:space:]]*initrd[[:space:]]' /boot/grub/grub.cfg)" ]] \
         && [[ -f /etc/default/grub-10_linux.avant-foyer ]]; then
        avertir "Menu de démarrage incomplet (image de démarrage absente) : retour au script GRUB d'origine."
        sudo install -m 755 /etc/default/grub-10_linux.avant-foyer /etc/grub.d/10_linux
        sed -i '/^grub-messages$/d' "$FOYER_ETAT/demarrage-modules" 2>/dev/null || true
        sudo grub-mkconfig -o /boot/grub/grub.cfg >>"$FOYER_ETAT/journal.log" 2>&1 || true
      fi
    else
      avertir "grub-mkconfig a échoué (détails dans le journal) ; le menu de démarrage précédent reste en place."
    fi
    rm -f "$FOYER_ETAT/.grub-a-regenerer"
  fi
  [[ "${1:-}" == grub ]] && return 0

  local images=() taille=0 libre
  for f in /boot/initramfs-*.img; do
    [[ -f "$f" && "$f" != *-fallback.img ]] || continue
    images+=("$f")
    (( $(stat -c %s "$f") > taille )) && taille=$(stat -c %s "$f")
  done
  libre=$(( $(df --output=avail -B1 /boot | tail -1) ))
  if (( libre < taille + 30 * 1024 * 1024 )); then
    avertir "Pas assez de place dans /boot ($((libre / 1048576)) Mo libres) : images de démarrage NON reconstruites. Rien n'est cassé ; voir « df -h /boot »."
    return 1
  fi
  sudo install -d -m 700 /var/lib/foyer/demarrage-avant
  for f in "${images[@]}"; do sudo cp -f "$f" /var/lib/foyer/demarrage-avant/; done

  info "Reconstruction de l'image de démarrage (mkinitcpio) : ne pas éteindre l'ordinateur pendant cette étape…"
  local ok=1
  sudo mkinitcpio -P >>"$FOYER_ETAT/journal.log" 2>&1 || ok=0
  # /boot est souvent en FAT (sans journal) : tout écrire sur le disque tout de
  # suite, pour qu'une coupure juste après ne laisse pas un fichier à moitié écrit.
  sync
  for f in "${images[@]}"; do
    if [[ ! -s "$f" ]] || ! sudo lsinitcpio "$f" >/dev/null 2>&1; then
      ok=0
      avertir "Image illisible : $f"
    fi
  done
  if ((ok)); then
    return 0
  fi
  for f in "${images[@]}"; do
    [[ -f "/var/lib/foyer/demarrage-avant/$(basename "$f")" ]] && sudo cp -f "/var/lib/foyer/demarrage-avant/$(basename "$f")" "$f"
  done
  erreur_demarrage="mkinitcpio a échoué : les images précédentes ont été remises. Avant de redémarrer, lance « sudo mkinitcpio -P » et vérifie qu'il ne signale pas d'erreur."
  avertir "$erreur_demarrage"
  notify-send -u critical -a Foyer "Démarrage" "$erreur_demarrage" 2>/dev/null || true
  return 1
}

# La dernière image de Plymouth reste affichée jusqu'à ce que l'écran suivant
# dessine : pas de noir entre le logo et l'effet « téléviseur ».
garder_image() {
  if ecrire_systeme /etc/systemd/system/plymouth-quit.service.d/foyer.conf <<'EOF'
# Géré par Foyer (foyer demarrage anime)
[Service]
ExecStart=
ExecStart=-/usr/bin/plymouth quit --retain-splash
EOF
  then
    sudo systemctl daemon-reload 2>/dev/null || true
  fi
}

# Démarrage sans texte : pilote graphique chargé tôt (le mot de passe du disque
# s'affiche alors dans l'écran animé, pas en mode texte), messages du noyau et
# de systemd masqués sauf erreur, menu GRUB caché (Échap pour l'afficher).
# Ce qui est ajouté est noté dans demarrage-params / demarrage-modules pour
# pouvoir tout retirer avec « foyer demarrage texte ».
# Ligne de 10_linux qui affiche un message : <tab>echo<tab>'$(echo "$message" | grub_quote)'
MOTIF_ECHO_GRUB="^[[:space:]]*echo[[:space:]]+'\\\$\\(echo \"\\\$message\" \\| grub_quote\\)'[[:space:]]*\$"
# fbcon=nodefer : la console prend l'écran tout de suite et l'efface. Sans lui,
# le pilote Intel reprend l'image du micrologiciel (logo du fabricant) et elle
# réapparaît à chaque passage par la console : après le mot de passe du disque,
# entre l'écran de connexion et le bureau. Avec lui, ces instants sont noirs.
PARAMS_PROPRES=(quiet splash loglevel=3 rd.udev.log_level=3 rd.systemd.show_status=auto systemd.show_status=auto vt.global_cursor_default=0 fbcon=nodefer)
demarrage_propre() {
  local mot changement=0 ok=1 gpu mod
  touch "$FOYER_ETAT/demarrage-params" "$FOYER_ETAT/demarrage-modules"
  for mot in "${PARAMS_PROPRES[@]}"; do
    grep -qxF "$mot" "$FOYER_ETAT/demarrage-params" && continue
    grep -qwF -- "$mot" /proc/cmdline && continue
    # Image unifiée (UKI) : les paramètres sont dans l'image, elle doit être refaite
    [[ -f /etc/kernel/cmdline ]] && IMAGE_A_REFAIRE=1
    if modifier_parametres ajouter "$mot"; then
      echo "$mot" >>"$FOYER_ETAT/demarrage-params"
      changement=1
    else
      ok=0
    fi
  done
  [[ "$ok" == 1 ]] || avertir "Chargeur de démarrage non reconnu : ajoute « ${PARAMS_PROPRES[*]} » aux paramètres du noyau à la main."
  gpu="$(lspci -nn | grep -Ei 'vga|3d|display' || true)"
  for mod in i915 amdgpu; do
    case "$mod" in
      i915) grep -qi intel <<<"$gpu" || continue ;;
      # Identifiant PCI du fabricant (1002 = AMD) : « ati » trouvait aussi « Corporation »
      amdgpu) grep -q '\[1002:' <<<"$gpu" || continue ;;
    esac
    grep -qE "^MODULES=.*\b$mod\b" /etc/mkinitcpio.conf && continue
    sudo sed -i -E "s/^MODULES=\(([^)]*)\)/MODULES=(\1 $mod)/; s/^MODULES=\( /MODULES=(/" /etc/mkinitcpio.conf
    echo "$mod" >>"$FOYER_ETAT/demarrage-modules"
    IMAGE_A_REFAIRE=1
    changement=1
  done
  if [[ -f /etc/default/grub ]] && ! grep -q '^GRUB_TIMEOUT_STYLE=hidden' /etc/default/grub; then
    sudo cp /etc/default/grub /etc/default/grub.avant-foyer-menu
    if grep -q '^#\?GRUB_TIMEOUT_STYLE=' /etc/default/grub; then
      sudo sed -i 's/^#\?GRUB_TIMEOUT_STYLE=.*/GRUB_TIMEOUT_STYLE=hidden/' /etc/default/grub
    else
      echo 'GRUB_TIMEOUT_STYLE=hidden' | sudo tee -a /etc/default/grub >/dev/null
    fi
    sudo sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=2/' /etc/default/grub
    echo grub-menu >>"$FOYER_ETAT/demarrage-modules"
    [[ -f /etc/default/grub ]] && pacman -Q grub >/dev/null 2>&1 && echo grub >"$FOYER_ETAT/.grub-a-regenerer"
    changement=1
  fi
  # « Chargement de Linux… » et « Chargement du disque mémoire initial… » : écrits
  # par GRUB sur fond noir avant le noyau. On retire ces deux « echo » du script
  # qui génère le menu. 10_linux est protégé par pacman : une mise à jour de grub
  # ne l'écrase pas (elle crée un .pacnew), la modification reste.
  local g=/etc/grub.d/10_linux
  if [[ -f "$g" ]] && pacman -Q grub >/dev/null 2>&1 && grep -qE "$MOTIF_ECHO_GRUB" "$g"; then
    sudo install -m 644 "$g" /etc/default/grub-10_linux.avant-foyer
    sudo sed -i -E "/$MOTIF_ECHO_GRUB/d" "$g"
    echo grub-messages >>"$FOYER_ETAT/demarrage-modules"
    echo grub >"$FOYER_ETAT/.grub-a-regenerer"
    changement=1
  fi
  [[ "$changement" == 1 ]]
}

# Image de démarrage allégée (GRUB la lit lentement : 168 Mo = ~7 s de plus) :
# - amdgpu ajouté par erreur sur les PC sans carte AMD (ancienne détection) ;
# - avec le pilote NVIDIA propriétaire, le crochet « kms » embarque le pilote
#   libre nouveau et ~100 Mo de micrologiciels NVIDIA qui ne servent jamais
#   (nouveau est désactivé). Le pilote Intel/AMD reste chargé tôt via MODULES.
alleger_image() {
  local gpu change=1
  gpu="$(lspci -nn | grep -Ei 'vga|3d|display' || true)"
  if grep -qE '^MODULES=.*\bamdgpu\b' /etc/mkinitcpio.conf && ! grep -q '\[1002:' <<<"$gpu"; then
    info "Image de démarrage : amdgpu retiré (pas de carte AMD)"
    sudo sed -i -E '/^MODULES=/ s/ ?\bamdgpu\b//; /^MODULES=/ s/\( /(/' /etc/mkinitcpio.conf
    sed -i '/^amdgpu$/d' "$FOYER_ETAT/demarrage-modules" 2>/dev/null || true
    change=0
  fi
  # (grep sur une substitution, pas un tube : avec pipefail, grep -q qui s'arrête
  # tôt peut faire échouer pacman par SIGPIPE et fausser le test)
  if grep -qE '^nvidia(-[0-9]+xx)?(-open)?(-dkms)?$' < <(pacman -Qq 2>/dev/null) \
     && grep -qE '^HOOKS=.*\bkms\b' /etc/mkinitcpio.conf; then
    info "Image de démarrage : sans nouveau ni micrologiciels NVIDIA (pilote propriétaire)"
    sudo cp -n /etc/mkinitcpio.conf /etc/mkinitcpio.conf.avant-allegement 2>/dev/null || true
    sudo sed -i -E '/^HOOKS=/ s/ kms\b//' /etc/mkinitcpio.conf
    echo kms >>"$FOYER_ETAT/image-allegee"
    change=0
  fi
  return "$change"
}
if [[ -f /etc/mkinitcpio.conf ]] && alleger_image; then
  regenerer
  info "Taille de l'image : $(du -h /boot/initramfs-linux.img 2>/dev/null | cut -f1)"
fi

# Démarrer sur un instantané (menu de démarrage › instantanés, grub-btrfs) : les
# instantanés de snapper sont en lecture seule, et une session graphique ne
# démarre pas sur un système en lecture seule. Le crochet grub-btrfs-overlayfs
# pose une couche en mémoire par-dessus (comme un live USB) : on peut alors
# démarrer sur l'état d'avant une mise à jour ratée et travailler normalement.
# Il n'agit que sur un instantané en lecture seule : sans effet au démarrage
# normal. Incompatible avec le crochet « systemd » de l'image : dans ce cas on
# n'y touche pas (le menu propose toujours les instantanés, sans session graphique).
instantanes_demarrables() {
  pacman -Q grub-btrfs >/dev/null 2>&1 || return 1
  [[ -f /usr/lib/initcpio/install/grub-btrfs-overlayfs ]] || return 1
  grep -lsq '^HOOKS=' /etc/mkinitcpio.conf.d/*.conf && return 1
  grep -qE '^HOOKS=.*\bgrub-btrfs-overlayfs\b' /etc/mkinitcpio.conf && return 1
  if grep -qE '^HOOKS=.*\bsystemd\b' /etc/mkinitcpio.conf || ! grep -qE '^HOOKS=.*\budev\b' /etc/mkinitcpio.conf; then
    info "Instantanés au démarrage : crochet overlayfs non posé (image de démarrage en mode systemd)"
    return 1
  fi
  info "Instantanés au démarrage : démarrer sur l'état d'avant une mise à jour (crochet overlayfs)"
  sudo cp -n /etc/mkinitcpio.conf /etc/mkinitcpio.conf.avant-instantanes 2>/dev/null || true
  sudo sed -i -E '/^HOOKS=/ s/\)[[:space:]]*$/ grub-btrfs-overlayfs)/' /etc/mkinitcpio.conf
  if ! grep -qE '^HOOKS=.*\bgrub-btrfs-overlayfs\)' /etc/mkinitcpio.conf; then
    avertir "Ligne HOOKS inattendue : crochet overlayfs non posé."
    sudo cp -f /etc/mkinitcpio.conf.avant-instantanes /etc/mkinitcpio.conf
    return 1
  fi
  return 0
}
if [[ -f /etc/mkinitcpio.conf ]] && instantanes_demarrables; then
  regenerer
fi

case "$DEMARRAGE" in
  anime)
    if [[ -f "$FOYER_ETAT/demarrage-active" ]]; then
      # Déjà en place : le thème est inclus dans l'image de démarrage, donc on
      # la reconstruit seulement s'il a changé.
      if ! diff -rq "$FOYER_DIR/defaults/plymouth" /usr/share/plymouth/themes/foyer >/dev/null 2>&1; then
        info "Nouvel écran de démarrage"
        sudo rm -f /usr/share/plymouth/themes/foyer/*
        sudo install -m 644 "$FOYER_DIR"/defaults/plymouth/* /usr/share/plymouth/themes/foyer/
        regenerer
      elif demarrage_propre; then
        info "Démarrage plus discret (pilote graphique tôt, messages masqués, menu caché)"
        # Seul le menu de GRUB a changé : pas besoin de refaire les images de démarrage
        if [[ -n "${IMAGE_A_REFAIRE:-}" ]]; then regenerer; else regenerer grub; fi
      fi
      garder_image
    else
      if grep -lsq '^HOOKS=' /etc/mkinitcpio.conf.d/*.conf; then
        avertir "Les « HOOKS » de mkinitcpio sont définis dans /etc/mkinitcpio.conf.d : écran de démarrage non installé, pour ne rien casser."
      elif ! grep -q '^HOOKS=' /etc/mkinitcpio.conf; then
        avertir "Ligne HOOKS introuvable dans /etc/mkinitcpio.conf : écran de démarrage non installé."
      else
        info "Écran de démarrage Foyer (Plymouth)"
        pacman_installer plymouth
        sudo install -d -m 755 /usr/share/plymouth/themes/foyer
        sudo install -m 644 "$FOYER_DIR"/defaults/plymouth/* /usr/share/plymouth/themes/foyer/
        sudo cp /etc/mkinitcpio.conf "/etc/mkinitcpio.conf.avant-foyer"
        if ! grep -qE '^HOOKS=.*\bplymouth\b' /etc/mkinitcpio.conf; then
          # Juste après udev (ou systemd) : avant « encrypt », pour que la
          # demande du mot de passe du disque s'affiche dans l'écran animé.
          if grep -qE '^HOOKS=.*\budev\b' /etc/mkinitcpio.conf; then
            sudo sed -i -E '/^HOOKS=/ s/\budev\b/udev plymouth/' /etc/mkinitcpio.conf
          else
            sudo sed -i -E '/^HOOKS=/ s/\bsystemd\b/systemd plymouth/' /etc/mkinitcpio.conf
          fi
        fi
        if ! grep -qE '^HOOKS=.*\bplymouth\b' /etc/mkinitcpio.conf; then
          avertir "Impossible de placer Plymouth dans mkinitcpio : abandon."
          sudo mv -f /etc/mkinitcpio.conf.avant-foyer /etc/mkinitcpio.conf
        else
          sudo plymouth-set-default-theme foyer
          : >"$FOYER_ETAT/demarrage-params"
          : >"$FOYER_ETAT/demarrage-modules"
          demarrage_propre || true
          garder_image
          regenerer
          echo plymouth >"$FOYER_ETAT/demarrage-active"
          info "Écran de démarrage activé : visible au prochain démarrage."
        fi
      fi
    fi
    ;;
  texte)
    if [[ -f "$FOYER_ETAT/demarrage-active" ]]; then
      info "Retour au démarrage en texte"
      sudo sed -i -E '/^HOOKS=/ s/ plymouth\b//' /etc/mkinitcpio.conf
      while read -r mod; do
        case "$mod" in
          grub-messages)
            [[ -f /etc/default/grub-10_linux.avant-foyer ]] \
              && sudo install -m 755 /etc/default/grub-10_linux.avant-foyer /etc/grub.d/10_linux
            echo grub >"$FOYER_ETAT/.grub-a-regenerer" ;;
          grub-menu)
            sudo sed -i 's/^GRUB_TIMEOUT_STYLE=hidden/GRUB_TIMEOUT_STYLE=menu/; s/^GRUB_TIMEOUT=2$/GRUB_TIMEOUT=5/' /etc/default/grub
            echo grub >"$FOYER_ETAT/.grub-a-regenerer" ;;
          ?*) sudo sed -i -E "/^MODULES=/ s/ ?\b$mod\b//" /etc/mkinitcpio.conf ;;
        esac
      done <"$FOYER_ETAT/demarrage-modules" 2>/dev/null || true
      while read -r mot; do
        [[ -n "$mot" ]] && modifier_parametres retirer "$mot" || true
      done <"$FOYER_ETAT/demarrage-params" 2>/dev/null || true
      sudo rm -f /etc/systemd/system/plymouth-quit.service.d/foyer.conf
      sudo systemctl daemon-reload 2>/dev/null || true
      regenerer
      rm -f "$FOYER_ETAT/demarrage-active" "$FOYER_ETAT/demarrage-params" "$FOYER_ETAT/demarrage-modules"
    fi
    ;;
  "") ;;
  *) avertir "Choix inconnu dans ~/.config/foyer/demarrage : $DEMARRAGE (anime ou texte)" ;;
esac
