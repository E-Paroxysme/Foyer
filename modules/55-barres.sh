#!/usr/bin/env bash
# Barres de titre pour toutes les fenêtres (réduire, agrandir, fermer) :
# extension officielle hyprbars (dépôt hyprland-plugins), compilée par Foyer
# contre les en-têtes du paquet hyprland installé.
#
# Pourquoi pas hyprpm : il compile la dernière version des extensions, qui suit
# la version de développement d'Hyprland, et échoue entre deux versions publiées
# (« Hyprland's ABI changed… failed to update »). Ici on essaie la dernière
# version, puis les précédentes, jusqu'à en trouver une qui compile avec
# l'Hyprland installé. Pas besoin d'être dans la session pour compiler.
# Relancé à chaque « foyer update » ; ne recompile que si Hyprland a changé.
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"

pacman_installer git make gcc pkgconf hyprland glaze pango cairo libdrm pixman libinput || true

etat="${XDG_STATE_HOME:-$HOME/.local/state}/foyer"
journal="$etat/hyprbars.log"
sources="${XDG_CACHE_HOME:-$HOME/.cache}/foyer/hyprland-plugins"
dest="$HOME/.local/share/foyer/extensions"
repere="$etat/barres-actives"
mkdir -p "$etat" "$dest" "$(dirname "$sources")"

version="$(pkg-config --modversion hyprland 2>/dev/null || pacman -Q hyprland | awk '{print $2}')"
cible="$dest/hyprbars-$version.so"

# Ancienne méthode (hyprpm) : on la retire, sinon Hyprland affiche à chaque
# démarrage « [hyprpm] Failed to load plugins: Outdated headers ».
if command -v hyprpm >/dev/null && hyprpm list 2>/dev/null | grep -q hyprland-plugins; then
  hyprpm disable hyprbars >/dev/null 2>&1 || true
  echo y | hyprpm remove https://github.com/hyprwm/hyprland-plugins >/dev/null 2>&1 \
    || echo y | hyprpm remove hyprland-plugins >/dev/null 2>&1 || true
fi

compiler() {
  info "Barres de titre : compilation pour Hyprland $version (une à quelques minutes)"
  echo "== $(date '+%F %T') · Hyprland $version" >>"$journal"
  if [[ -d "$sources/.git" ]]; then
    git -C "$sources" fetch -q --depth 60 origin main >>"$journal" 2>&1 || true
    git -C "$sources" reset -q --hard origin/main >>"$journal" 2>&1 || true
  else
    git clone -q --depth 60 https://github.com/hyprwm/hyprland-plugins "$sources" >>"$journal" 2>&1 \
      || { avertir "Téléchargement de hyprland-plugins impossible (détails : $journal)."; return 1; }
  fi
  # Candidats : la dernière version, puis chaque modification précédente de hyprbars.
  mapfile -t essais < <(git -C "$sources" log --format=%H -n 12 -- hyprbars)
  reussi=""
  for c in "${essais[@]}"; do
    git -C "$sources" checkout -q --detach "$c" >>"$journal" 2>&1 || continue
    echo "-- essai $(git -C "$sources" log -1 --format='%h %cs %s')" >>"$journal"
    rm -f "$sources/hyprbars/hyprbars.so"
    if make -C "$sources/hyprbars" all >>"$journal" 2>&1; then
      reussi="$c"
      break
    fi
  done
  if [[ -z "$reussi" ]]; then
    rm -f "$repere"
    avertir "Aucune version de hyprbars ne compile avec Hyprland $version (détails : $journal)."
    avertir "Les fenêtres gardent leurs propres boutons ; nouvel essai au prochain « foyer update »."
    return 1
  fi
  install -m 644 "$sources/hyprbars/hyprbars.so" "$cible"
  # On ne garde que l'extension de la version installée.
  find "$dest" -name 'hyprbars-*.so' ! -name "$(basename "$cible")" -delete 2>/dev/null || true
  info "Barres de titre compilées (hyprland-plugins $(git -C "$sources" log -1 --format='%h du %cs' "$reussi"))"
  return 0
}

if [[ ! -f "$cible" ]]; then
  compiler || exit 0
fi
ln -sfn "$cible" "$dest/hyprbars.so"
touch "$repere"

# Dans la session : chargement tout de suite (sinon au prochain démarrage).
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
  if ! hyprctl plugin list 2>/dev/null | grep -qi hyprbars; then
    hyprctl plugin load "$dest/hyprbars.so" >>"$journal" 2>&1 || true
  fi
  # Hyprland en marche = Hyprland installé, et l'extension ne se charge quand
  # même pas : elle a été compilée contre d'autres en-têtes (mise à jour d'Arch
  # entre-temps). On la recompile une fois et on réessaie.
  en_marche="$(hyprctl version 2>/dev/null | head -1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)"
  if ! hyprctl plugin list 2>/dev/null | grep -qi hyprbars && [[ -n "$en_marche" && "$version" == "$en_marche"* ]]; then
    info "Barres de titre : l'extension ne se charge pas, nouvelle compilation"
    hyprctl plugin load "$dest/hyprbars.so" >>"$journal" 2>&1 || true
    if ! hyprctl plugin list 2>/dev/null | grep -qi hyprbars; then
      rm -f "$cible"
      if compiler; then
        ln -sfn "$cible" "$dest/hyprbars.so"
        hyprctl plugin load "$dest/hyprbars.so" >>"$journal" 2>&1 || true
      fi
    fi
  fi
  if hyprctl plugin list 2>/dev/null | grep -qi hyprbars; then
    info "Barres de titre actives"
  elif [[ -n "$en_marche" && "$version" != "$en_marche"* ]]; then
    avertir "Barres de titre prêtes pour Hyprland $version : elles apparaîtront après le prochain redémarrage (Hyprland $en_marche encore en marche)."
  else
    avertir "Barres de titre : chargement impossible (détails : $journal, dernières lignes ci-dessous)."
    tail -n 5 "$journal" >&2 || true
  fi
  # Le terminal prend la barre de hyprbars ; les barres prennent les couleurs du thème.
  bash "$FOYER_DIR/modules/45-theme.sh" >/dev/null 2>&1 || true
  hyprctl reload >/dev/null 2>&1 || true
fi
