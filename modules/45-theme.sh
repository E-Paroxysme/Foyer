#!/usr/bin/env bash
# shellcheck disable=SC2088
# Thème : un seul fichier décide des couleurs, de la police, des arrondis et des
# animations de tout le bureau (hub, pastille, fenêtres, terminal, lanceur,
# écran de verrouillage, applications GTK).
#   Thème par défaut : defaults/foyer/theme.json (géré par Foyer)
#   Tes réglages     : ~/.config/foyer/theme.json (jamais écrasé ; seules les
#                      valeurs que tu y mets remplacent celles par défaut)
# Relancer après une modification : foyer theme
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"

D="$FOYER_DIR/defaults"
M="$D/modeles"
perso="$FOYER_CONFIG/foyer/theme.json"
final="$FOYER_CONFIG/quickshell/foyer/theme.json"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/foyer"
mkdir -p "$FOYER_CONFIG/foyer" "$FOYER_CONFIG/quickshell/foyer" "$cache"

if [[ ! -f "$perso" ]]; then
  cat >"$perso" <<'EOF'
{
  "description": "Tes réglages de thème. Choisis un thème avec « foyer theme <nom> » (liste : foyer theme liste). Pour aller plus loin, ajoute ici seulement ce que tu veux changer, avec les mêmes noms que dans ~/.local/share/foyer/defaults/foyer/theme.json, puis lance : foyer theme. Exemple : \"couleurs\": { \"accent\": \"#5aa0e8\" }",
  "base": "braise"
}
EOF
  info "Fichier de thème personnel créé : ~/.config/foyer/theme.json"
fi

# Thème de base choisi (« foyer theme <nom> ») : braise si rien n'est indiqué.
base="$(jq -r '.base // "braise"' "$perso" 2>/dev/null || echo braise)"
[[ -f "$D/themes/$base.json" ]] || { avertir "Thème « $base » inconnu : braise utilisé."; base=braise; }
info "Thème : $base, avec tes réglages personnels"

# Couleurs tirées du fond d'écran (« couleursFond » : sobre, fidele ou
# expressif) : elles remplacent celles du thème de base ; tes retouches
# personnelles passent encore par-dessus. Pas quand le fond est lui-même
# dessiné aux couleurs du thème (repère fond.auto) : ce serait circulaire.
palette="$cache/palette-fond.json"
echo '{}' >"$palette.vide"
source_palette="$palette.vide"
style_fond="$(jq -r '.couleursFond // "non"' "$perso" 2>/dev/null || echo non)"
fond_actuel="$FOYER_CONFIG/foyer/fond.jpg"
if [[ "$style_fond" =~ ^(sobre|fidele|expressif)$ && -f "$fond_actuel" && ! -f "$FOYER_CONFIG/foyer/fond.auto" ]]; then
  mode_base="$(jq -r '.mode // "sombre"' "$D/themes/$base.json")"
  options=(--style "$style_fond" --mode "$mode_base")
  [[ "$(jq -r '.style // ""' "$D/themes/$base.json")" == retro ]] && options+=(--retro)
  empreinte_palette="$(stat -c '%Y %s' "$fond_actuel") ${options[*]} v1"
  if [[ -s "$palette" && "$(cat "$palette.empreinte" 2>/dev/null)" == "$empreinte_palette" ]]; then
    source_palette="$palette"
  elif "$FOYER_DIR/bin/foyer-palette" "${options[@]}" "$fond_actuel" >"$palette.tmp" 2>/dev/null; then
    mv -f "$palette.tmp" "$palette"
    echo "$empreinte_palette" >"$palette.empreinte"
    source_palette="$palette"
    info "Thème : couleurs tirées du fond d'écran ($style_fond)"
  else
    rm -f "$palette.tmp"
    avertir "Couleurs du fond d'écran non calculées : couleurs du thème utilisées."
  fi
fi

tmp="$(mktemp)"
# « nom » : le thème choisi (le thème par défaut porte « braise »)
if ! jq -s --arg nom "$base" '(.[0] * .[1] * .[2] * .[3]) + {nom: $nom}' "$D/foyer/theme.json" "$D/themes/$base.json" "$source_palette" "$perso" >"$tmp" 2>/dev/null; then
  avertir "Le fichier ~/.config/foyer/theme.json est illisible (virgule oubliée ?) : thème par défaut utilisé."
  jq -s --arg nom "$base" '(.[0] * .[1]) + {nom: $nom}' "$D/foyer/theme.json" "$D/themes/$base.json" >"$tmp"
fi
rm -f "$palette.vide"
# Couleurs du terminal : celles que le thème ne donne pas viennent de ses rôles
# (rouge = danger, vert = succès, jaune = accent clair, blanc vif = texte).
# Texte couleur d'accent absent (thèmes sombres) : l'accent lui-même, comme dans l'interface.
jq '.couleurs.accentTexte //= .couleurs.accent
    | .terminal = ({r1: .couleurs.danger, r2: .couleurs.succes, r3: .couleurs.accentClair, b7: .couleurs.texte}
                   + (.terminal // {}))' "$tmp" >"$tmp.t" && mv -f "$tmp.t" "$tmp"
deposer "$tmp" "$final"
rm -f "$tmp"

# --- Valeurs pour les modèles : « chemin.de.la.cle<TAB>valeur » ---------------
valeurs="$(mktemp)"
jq -r 'paths(scalars) as $p | "\($p | map(tostring) | join("."))\t\(getpath($p))"' "$final" \
  | awk -F'\t' '
      function hex(h) { return index("0123456789abcdef", tolower(h)) - 1 }
      { print
        if ($2 ~ /^#[0-9a-fA-F]{6}$/) {
          # .nu : sans le # ; .rgb : « r, g, b » en décimal (selon le format attendu)
          print $1 ".nu\t" substr($2, 2)
          r = hex(substr($2, 2, 1)) * 16 + hex(substr($2, 3, 1))
          g = hex(substr($2, 4, 1)) * 16 + hex(substr($2, 5, 1))
          b = hex(substr($2, 6, 1)) * 16 + hex(substr($2, 7, 1))
          print $1 ".rgb\t" r ", " g ", " b
        } }' >"$valeurs"

# Mode clair (thème Atelier) : applications GTK en clair, palette du terminal
# adaptée (le « blanc » et le « noir » des programmes s'inversent).
# Mode clair (thème Atelier) : applications GTK en clair. Les couleurs du
# terminal viennent du thème (section « terminal »).
if [[ "$(jq -r '.mode // "sombre"' "$final")" == "clair" ]]; then
  printf 'gtk.schema\tprefer-light\nnvim.fond\tlight\n' >>"$valeurs"
else
  printf 'gtk.schema\tprefer-dark\nnvim.fond\tdark\n' >>"$valeurs"
fi

# Thème GTK 3 « Foyer » (bin/foyer-applis), lu aussi par Firefox
if [[ "$(jq -r '.applis.couleurs != false' "$final")" == true ]]; then
  printf 'gtk.theme\tFoyer\n' >>"$valeurs"
else
  printf 'gtk.theme\t\n' >>"$valeurs"
fi

profil="$(cat "$FOYER_CONFIG/foyer/profil-graphique" 2>/dev/null || echo normal)"
if [[ "$profil" == "eco" ]]; then
  printf 'eco.barres\t12\neco.images\t20\n' >>"$valeurs"
else
  printf 'eco.barres\t24\neco.images\t30\n' >>"$valeurs"
fi
utilisateur="${USER:-$(id -un)}"
nom="$(jq -r '.compte.nom // ""' "$FOYER_CONFIG/foyer/reglages.json" 2>/dev/null || true)"
[[ -n "$nom" ]] || nom="$(getent passwd "$utilisateur" | cut -d: -f5 | cut -d, -f1)"
printf 'verrou.nom\t%s\nverrou.image\t%s\n' "${nom:-$utilisateur}" "$cache/verrou.png" >>"$valeurs"
# Langue : consigne de l'écran de verrouillage et format de la date
if [[ "$(langue_foyer)" == fr ]]; then locale_date=fr_FR.UTF-8; else locale_date=en_GB.UTF-8; fi
printf 'verrou.consigne\t%s\nlangue.locale\t%s\n' "$(t "Tape ton mot de passe")" "$locale_date" >>"$valeurs"

# Barre de titre du terminal : celle de hyprbars quand l'extension est active
# (repère posé par le module barres), sinon celle de foot.
if [[ -f "${XDG_STATE_HOME:-$HOME/.local/state}/foyer/barres-actives" ]]; then
  printf 'fenetres.decorationsTerminal\tserver\n' >>"$valeurs"
else
  printf 'fenetres.decorationsTerminal\tclient\n' >>"$valeurs"
fi

# --- Icônes des dossiers aux couleurs du thème --------------------------------
# Petit thème d'icônes « Foyer » dans ~/.local/share/icons : il ne contient que
# les dossiers (pris dans Papirus, dans la couleur du thème) et laisse tout le
# reste à Adwaita, pour garder les icônes officielles des applications.
icones_dossiers() {
  local papirus="${FOYER_PAPIRUS:-/usr/share/icons/Papirus}" couleur dest taille f nom n
  couleur="$(jq -r '.icones.dossiers // "blue"' "$final")"
  dest="${XDG_DATA_HOME:-$HOME/.local/share}/icons/Foyer"
  [[ -d "$papirus" ]] || { avertir "Papirus absent : icônes de dossiers par défaut."; return 1; }
  [[ -e "$papirus/64x64/places/folder-$couleur.svg" ]] || { avertir "Couleur de dossiers inconnue : $couleur."; return 1; }
  rm -rf "$dest"; mkdir -p "$dest"
  local dossiers=()
  for taille in 16 22 24 32 48 64; do
    [[ -d "$papirus/${taille}x${taille}/places" ]] || continue
    mkdir -p "$dest/${taille}x${taille}/places"
    dossiers+=("${taille}x${taille}/places")
    # folder-<couleur>-documents.svg → folder-documents.svg, user-<couleur>-home.svg → user-home.svg…
    for f in "$papirus/${taille}x${taille}/places"/{folder,user}-"$couleur"{,-*}.svg; do
      [[ -e "$f" ]] || continue
      nom="$(basename "$f")"; nom="${nom/-$couleur/}"
      ln -sf "$f" "$dest/${taille}x${taille}/places/$nom"
    done
    # Alias de Papirus (inode-directory.svg → folder.svg…) qui pointent vers nos dossiers.
    for f in "$papirus/${taille}x${taille}/places"/*.svg; do
      [[ -L "$f" ]] || continue
      nom="$(basename "$f")"; n="$(readlink "$f")"
      [[ "$n" != */* && ! -e "$dest/${taille}x${taille}/places/$nom" && -e "$dest/${taille}x${taille}/places/$n" ]] \
        && ln -s "$n" "$dest/${taille}x${taille}/places/$nom"
    done
  done
  {
    echo "[Icon Theme]"
    echo "Name=Foyer"
    echo "Comment=Dossiers aux couleurs du thème Foyer (généré par « foyer theme »)"
    echo "Inherits=Adwaita,hicolor"
    echo "Directories=$(IFS=,; echo "${dossiers[*]}")"
    for f in "${dossiers[@]}"; do
      taille="${f%%x*}"
      echo; echo "[$f]"; echo "Context=Places"; echo "Size=$taille"
      if [[ "$taille" == 64 ]]; then echo "Type=Scalable"; echo "MinSize=64"; echo "MaxSize=512"; else echo "Type=Fixed"; fi
    done
  } >"$dest/index.theme"
  info "Thème : dossiers $couleur"
}
if icones_dossiers; then
  printf 'icones.theme\tFoyer\n' >>"$valeurs"
else
  printf 'icones.theme\tAdwaita\n' >>"$valeurs"
fi

valeur() { awk -F'\t' -v k="$1" '$1 == k { print $2; exit }' "$valeurs"; }

# Remplace chaque @@cle@@ d'un modèle par sa valeur, et dépose le résultat.
rendre() {
  local modele="$1" cible="$2" sortie
  sortie="$(mktemp)"
  awk -F'\t' '
    NR == FNR { v[$1] = $2; next }
    {
      ligne = $0; res = ""
      while (match(ligne, /@@[^@]+@@/)) {
        cle = substr(ligne, RSTART + 2, RLENGTH - 4)
        res = res substr(ligne, 1, RSTART - 1) ((cle in v) ? v[cle] : "")
        ligne = substr(ligne, RSTART + RLENGTH)
      }
      print res ligne
    }' "$valeurs" "$modele" >"$sortie"
  deposer "$sortie" "$cible"
  rm -f "$sortie"
}

info "Thème : fenêtres, terminal, lanceur, notifications de secours, égaliseur"
rendre "$M/theme.lua"      "$FOYER_CONFIG/hypr/theme.lua"
rendre "$M/foot.ini"       "$FOYER_CONFIG/foot/foot.ini"
rendre "$M/fuzzel.ini"     "$FOYER_CONFIG/fuzzel/fuzzel.ini"
rendre "$M/mako.conf"      "$FOYER_CONFIG/mako/config"
# Fichiers fabriqués à partir du thème (jamais à modifier à la main) : dans
# l'état de Foyer, pas dans tes réglages (docs/FICHIERS.md).
GENERE="$HOME/.local/state/foyer/genere"
mkdir -p "$GENERE"
rendre "$M/cava.conf"      "$GENERE/cava.conf"
rendre "$M/hyprlock.conf"  "$FOYER_CONFIG/hypr/hyprlock.conf"
rendre "$M/session.sh"     "$GENERE/session-theme.sh"

info "Thème : Firefox, applications GTK et KDE"
"$FOYER_DIR/bin/foyer-applis" appliquer "$final" || avertir "Couleurs des applications non appliquées."

info "Thème : btop, Neovim, fzf et bat"
# btop : le thème de Foyer, choisi dans btop.conf (seule cette ligne est
# touchée ; btop écrit le reste lui-même).
rendre "$M/btop.theme" "$FOYER_CONFIG/btop/themes/foyer.theme"
btop_conf="$FOYER_CONFIG/btop/btop.conf"
if [[ -f "$btop_conf" ]] && grep -q '^color_theme' "$btop_conf"; then
  sed -i "s|^color_theme = .*|color_theme = \"$FOYER_CONFIG/btop/themes/foyer.theme\"|" "$btop_conf"
else
  printf 'color_theme = "%s"\ntheme_background = False\n' "$FOYER_CONFIG/btop/themes/foyer.theme" >>"$btop_conf"
fi
# Neovim : « :colorscheme foyer » ; activé d'office seulement s'il n'a pas
# encore de configuration (sinon la tienne décide).
rendre "$M/nvim-foyer.lua" "$FOYER_CONFIG/nvim/colors/foyer.lua"
nvim_init="$FOYER_CONFIG/nvim/init.lua"
if [[ ! -e "$nvim_init" && ! -e "$FOYER_CONFIG/nvim/init.vim" ]]; then
  printf '%s\n' "-- Géré par Foyer tant que tu ne le modifies pas : couleurs du bureau." 'vim.cmd.colorscheme("foyer")' >"$nvim_init"
fi
# fzf et bat (terminal) : lus par ~/.bashrc
rendre "$M/shell-theme.sh" "$GENERE/shell-theme.sh"
touch "$HOME/.bashrc"
if ! grep -q '# Foyer : couleurs du terminal' "$HOME/.bashrc"; then
  printf '%s\n' '# Foyer : couleurs du terminal (fzf, bat)' \
    '[ -f "$HOME/.local/state/foyer/genere/shell-theme.sh" ] && . "$HOME/.local/state/foyer/genere/shell-theme.sh"' >>"$HOME/.bashrc"
fi

# --- Modèles ajoutés : les tiens et ceux de l'ambiance active ------------------
# Un dossier « modeles » avec cibles.json : { "fichier.tpl": "~/.config/appli/fichier" }.
# Mêmes repères que les modèles de Foyer (@@couleurs.accent@@, .nu, .rgb).
# Les cibles restent dans ~/.config, sans écraser les fichiers de démarrage du
# shell (un modèle ne doit pas pouvoir y glisser des commandes).
modeles_ajoutes() {
  local dossier="$1" modele cible
  [[ -f "$dossier/cibles.json" ]] || return 0
  while IFS=$'\t' read -r modele cible; do
    [[ -n "$modele" && -f "$dossier/$modele" ]] || continue
    cible="${cible/#\~/$HOME}"
    cible="$(realpath -m "$cible")"
    case "$cible" in
      "$FOYER_CONFIG"/*) ;;
      *) avertir "Modèle $modele : cible hors de ~/.config refusée ($cible)."; continue ;;
    esac
    case "$cible" in
      "$FOYER_CONFIG"/foyer/*|"$FOYER_CONFIG"/hypr/*|"$FOYER_CONFIG"/quickshell/*|"$FOYER_CONFIG"/systemd/*|"$FOYER_CONFIG"/uwsm/*|"$FOYER_CONFIG"/autostart/*|"$FOYER_CONFIG"/environment.d/*)
        avertir "Modèle $modele : cible réservée refusée ($cible)."; continue ;;
    esac
    rendre "$dossier/$modele" "$cible"
  done < <(jq -r 'to_entries[] | "\(.key)\t\(.value)"' "$dossier/cibles.json" 2>/dev/null)
}
modeles_ajoutes "$FOYER_CONFIG/foyer/modeles"
modeles_ajoutes "${XDG_STATE_HOME:-$HOME/.local/state}/foyer/ambiance/modeles"
rm -f "$FOYER_CONFIG/foyer/cava.conf" "$FOYER_CONFIG/foyer/session-theme.sh"   # anciens emplacements

# --- Fond d'écran aux couleurs du thème ------------------------------------------
# Tant que tu n'as pas choisi ton propre fond (fichier repère fond.auto), le fond
# est dessiné avec les couleurs du thème, comme sur les maquettes.
generer_fond() {
  local fond="$FOYER_CONFIG/foyer/fond.jpg" repere="$FOYER_CONFIG/foyer/fond.auto"
  local dessine="$cache/fond-theme.jpg" pur empreinte style
  # Ancien fond par défaut encore en place : il devient automatique.
  if [[ ! -f "$fond" ]] || cmp -s "$fond" "$D/fonds/braise.jpg"; then
    : >"$repere"
  fi
  # Le dessin suit le thème choisi et tes retouches, jamais les couleurs tirées
  # d'un fond (ce serait circulaire). Il est toujours tenu à jour dans le cache,
  # pour rester proposé parmi les fonds (Réglages, carrousel), même quand tu
  # utilises une autre image.
  pur="$(mktemp)"
  jq -s '.[0] * .[1] * .[2]' "$D/foyer/theme.json" "$D/themes/$base.json" "$perso" >"$pur" 2>/dev/null \
    || jq -s '.[0] * .[1]' "$D/foyer/theme.json" "$D/themes/$base.json" >"$pur"
  lire() { jq -r --arg k "$1" 'getpath($k | split(".")) // empty' "$pur"; }
  style="$(lire style)"
  empreinte="$(lire couleurs.accent) $(lire couleurs.accentFonce) $(lire couleurs.panneau) $style v2"
  if [[ ! -f "$dessine" || "$(cat "$dessine.empreinte" 2>/dev/null)" != "$empreinte" ]]; then
    info "Thème : fond d'écran aux couleurs du thème"
    local dessin=("$(lire couleurs.accent)" "$(lire couleurs.accentFonce)" "$(lire couleurs.panneau)")
    if [[ "$style" == "retro" ]]; then
      dessin=(--atelier "$(lire retro.fond)" "$(lire couleurs.accent)" "$(lire retro.toucheBord)")
    fi
    if "$FOYER_DIR/bin/foyer-fond" "${dessin[@]}" "$dessine.tmp.jpg"; then
      mv -f "$dessine.tmp.jpg" "$dessine"
      echo "$empreinte" >"$dessine.empreinte"
    else
      rm -f "$dessine.tmp.jpg" "$pur"
      avertir "Fond d'écran du thème non généré."
      return 0
    fi
  fi
  rm -f "$pur"
  # Fond automatique choisi : le dessin devient le fond (s'il a changé).
  [[ -f "$repere" ]] || return 0
  [[ -f "$fond" && "$(cat "$repere")" == "$empreinte" ]] && return 0
  cp -f "$dessine" "$fond"
  rm -f "$FOYER_CONFIG/foyer"/fond-anime.*
  echo "$empreinte" >"$repere"
  echo "$dessine" >"$FOYER_CONFIG/foyer/fond.source"
  if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
    env -u FOYER_DIR -u FOYER_RELANCE -u FOYER_RELAIS "$FOYER_DIR/bin/foyer-afficher-fond" "$fond" || true
  fi
}
generer_fond || true

# --- Image de l'écran de verrouillage -----------------------------------------
# Fond d'écran + icône du compte au centre ; la moitié droite est floutée (verre).
# Refaite seulement si le fond, l'icône ou la couleur ont changé.
generer_verrou() {
  local magick=magick
  command -v magick >/dev/null || magick=convert
  command -v "$magick" >/dev/null || { avertir "ImageMagick absent : écran de verrouillage sans image."; return 0; }
  local fond="$FOYER_CONFIG/foyer/fond.jpg" face="$HOME/.face" accent panneau empreinte
  [[ -f "$fond" ]] || return 0
  accent="$(valeur couleurs.accent)"; panneau="$(valeur couleurs.panneau)"
  empreinte="$( { sha256sum "$fond"; [[ -f "$face" ]] && sha256sum "$face"; echo "$accent $panneau v1"; } | sha256sum | cut -c1-16)"
  [[ -f "$cache/verrou.png" && "$(cat "$cache/verrou.empreinte" 2>/dev/null)" == "$empreinte" ]] && return 0

  info "Thème : image de l'écran de verrouillage"
  local w=1920 h=1080 r=210 t
  t="$(mktemp -d)"
  "$magick" "$fond" -resize "${w}x${h}^" -gravity center -extent "${w}x${h}" "$t/base.png"
  if [[ -f "$face" ]]; then
    "$magick" "$face" -resize "$((2 * r))x$((2 * r))^" -gravity center -extent "$((2 * r))x$((2 * r))" \
      \( -size "$((2 * r))x$((2 * r))" xc:black -fill white -draw "circle $r,$r $r,0" \) \
      -alpha off -compose CopyOpacity -composite "$t/icone.png"
  else
    "$magick" -size "$((2 * r))x$((2 * r))" xc:none -fill "$accent" -draw "circle $r,$r $r,0" "$t/icone.png"
  fi
  "$magick" "$t/base.png" "$t/icone.png" -gravity center -compose over -composite "$t/avec.png"
  "$magick" "$t/avec.png" -crop "$((w / 2))x${h}+$((w / 2))+0" +repage -blur 0x30 \
    -fill "$panneau" -colorize 28 "$t/droite.png"
  "$magick" "$t/avec.png" -fill black -colorize 18 \
    "$t/droite.png" -geometry "+$((w / 2))+0" -compose over -composite \
    -fill "rgba(255,255,255,0.14)" -draw "line $((w / 2)),0 $((w / 2)),$h" \
    "$cache/verrou.png"
  echo "$empreinte" >"$cache/verrou.empreinte"
  rm -rf "$t"
}
generer_verrou || avertir "Image de l'écran de verrouillage non générée (voir le journal)."

# Applications GTK : appliqué tout de suite si une session est ouverte.
if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
  sh "$GENERE/session-theme.sh" >/dev/null 2>&1 || true
  command -v makoctl >/dev/null && makoctl reload >/dev/null 2>&1 || true
fi
rm -f "$valeurs"
