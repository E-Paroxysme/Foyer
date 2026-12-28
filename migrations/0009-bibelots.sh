#!/usr/bin/env bash
# La carte des chapitres est devenue un bibelot (BibelotChapitres.qml) : on retire
# l'ancien fichier de l'interface, que rien ne charge plus.
set -euo pipefail
rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/foyer/BureauChapitres.qml"
