#!/usr/bin/env bash
# Tous les tests de Foyer. Lancer depuis n'importe où : tests/lancer.sh
#   tests/lancer.sh rapide   sans le banc d'essai QML (pas besoin de PySide6)
# Utilisé aussi par GitHub Actions (.github/workflows/tests.yml).
set -uo pipefail
ICI="$(cd "$(dirname "$0")" && pwd)"
R="$(dirname "$ICI")"
cd "$R"
echecs=()
etape() { printf '\n\033[1m== %s\033[0m\n' "$1"; }
verifier() { local nom="$1"; shift; if "$@"; then echo "ok   $nom"; else echo "ÉCHEC $nom"; echecs+=("$nom"); fi; }

etape "Syntaxe des scripts"
for f in install.sh live.sh modules/*.sh bin/foyer bin/foyer-installateur bin/foyer-secours bin/foyer-barres bin/foyer-capture; do
  [[ -f "$f" ]] && verifier "bash -n $f" bash -n "$f"
done
verifier "sh -n foyer-deroulant" sh -n bin/foyer-deroulant
verifier "sh -n foyer-greeter" sh -n defaults/greeter/foyer-greeter
verifier "sh -n alerte-disque" sh -n defaults/systeme/alerte-disque
for f in bin/*; do
  head -1 "$f" | grep -q python && verifier "python $f" python3 -c "import ast,sys; ast.parse(open('$f').read())"
done
if command -v shellcheck >/dev/null; then
  verifier "shellcheck (erreurs)" shellcheck -S error -x install.sh live.sh modules/*.sh bin/foyer bin/foyer-secours
else
  echo "(shellcheck absent : sauté)"
fi

etape "Configuration Hyprland (Lua)"
luac=$(command -v luac5.4 || command -v luac || true)
if [[ -n "$luac" ]]; then
  for f in defaults/hypr/*.lua; do
    [[ -f "$f" ]] && verifier "luac $f" "$luac" -p "$f"
  done
else
  echo "(luac absent : sauté)"
fi

etape "Empreintes des modules (foyer update ne doit rien sauter à tort)"
verifier "empreintes.py" python3 tests/empreintes.py

etape "Disposition du hub (Disposition.js)"
if command -v node >/dev/null; then verifier "disposition.test.js" node tests/disposition.test.js; verifier "codes.test.js" node tests/codes.test.js; verifier "bibelots.test.js" node tests/bibelots.test.js; else echo "(node absent : sauté)"; fi

etape "Menu de démarrage (GRUB)"
verifier "grub_scripts.sh" bash tests/grub_scripts.sh

etape "Traductions (interface en anglais)"
verifier "traductions.py" python3 tests/traductions.py
verifier "raccourcis.py" python3 tests/raccourcis.py
verifier "couleurs.py" python3 tests/couleurs.py
verifier "palette.py" python3 tests/palette.py
verifier "ambiances.py" python3 tests/ambiances.py
verifier "modeles.py" python3 tests/modeles.py
verifier "chapitres.py" python3 tests/chapitres.py
verifier "bibelots.py" python3 tests/bibelots.py
verifier "applis.py" python3 tests/applis.py

etape "Scripts Python (épingler, news, mémoire, disposition, mesure)"
verifier "test_scripts.py" python3 -m unittest -q tests/test_scripts.py

etape "Écran de connexion : pas de boucle"
verifier "greeter_boucle.sh" bash tests/greeter_boucle.sh

if [[ "${1:-}" != rapide ]]; then
  etape "Banc d'essai QML (hub, tous les écrans, deux thèmes)"
  export QT_QPA_PLATFORM=offscreen
  for theme in atelier braise; do
    verifier "hub $theme" python3 tests/banc/banc.py "$theme" accueil vue:reglages vue:applications vue:calendrier vue:mixeur vue:meteo vue:radio vue:logitheque appel:hub.modifier appel:hub.mesurer attente:6000
  done
  verifier "hub en anglais" env LANGUE=en python3 tests/banc/banc.py atelier accueil vue:reglages vue:applications vue:pressepapier appel:hub.modifier
  verifier "ambiance à éléments, carrousel" env AMBIANCE=defaults/ambiances/barre-du-haut python3 tests/banc/banc.py ocean appel:racine.basculerFonds attente:500 vue:reglages 'vprop:vueReglages.page="fond"' fenetres
  verifier "toutes les rubriques des Réglages" python3 tests/banc/banc.py braise vue:reglages 'vprop:vueReglages.page="accueil"' attente:150 'vprop:vueReglages.page="compte"' attente:150 'vprop:vueReglages.page="wifi"' attente:150 'vprop:vueReglages.page="bluetooth"' attente:150 'vprop:vueReglages.page="ecrans"' attente:150 'vprop:vueReglages.page="son"' attente:150 'vprop:vueReglages.page="entrees"' attente:150 'vprop:vueReglages.page="imprimantes"' attente:150 'vprop:vueReglages.page="telephone"' attente:150 'vprop:vueReglages.page="fond"' attente:150 'vprop:vueReglages.page="theme"' attente:150 'vprop:vueReglages.page="hub"' attente:150 'vprop:vueReglages.page="notifications"' attente:150 'vprop:vueReglages.page="confidentialite"' attente:150 'vprop:vueReglages.page="agendas"' attente:150 'vprop:vueReglages.page="applications"' attente:150 'vprop:vueReglages.page="energie"' attente:150 'vprop:vueReglages.page="stockage"' attente:150 'vprop:vueReglages.page="langue"' attente:150 'vprop:vueReglages.page="maj"' attente:150 'vprop:vueReglages.page="accessibilite"' attente:150 'vprop:vueReglages.page="systeme"' attente:150
  verifier "notifications non lues" bash tests/non_lues.sh
  verifier "bibelots Atelier, tableau des séries" env BIBELOTS=1 python3 tests/banc/banc.py atelier attente:900 bureau bprop:panneauChapitres=true attente:500 cap:PanneauChapitres=series
  verifier "bibelots Braise, petit écran, anglais" env BIBELOTS=1 LANGUE=en ECRAN=1280x720 python3 tests/banc/banc.py braise attente:900 bureau bprop:panneauChapitres=true attente:500
  verifier "ranger le bureau (souris)" python3 tests/bureau.py
  verifier "écran de connexion" python3 tests/banc/greeter.py
  etape "Modules du hub réduits (rien ne sort du cadre)"
  verifier "audit du hub" python3 tests/audit_hub.py atelier braise
fi

echo
if ((${#echecs[@]})); then
  printf '\033[1;31m%s test(s) en échec :\033[0m %s\n' "${#echecs[@]}" "${echecs[*]}"
  exit 1
fi
printf '\033[1;32mTout est bon.\033[0m\n'
