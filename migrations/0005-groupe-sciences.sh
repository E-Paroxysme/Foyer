#!/usr/bin/env bash
# Les groupes « si » et « snt » sont réunis dans « sciences » : la liste des
# groupes choisis est mise à jour (les logiciels déjà installés restent).
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"
f="$FOYER_CONFIG/foyer/groupes"
[[ -f "$f" ]] || exit 0
grep -qxE 'si|snt' "$f" || exit 0
{ grep -vxE 'si|snt|sciences' "$f" || true; echo sciences; } >"$f.tmp" && mv "$f.tmp" "$f"
info "Groupes : « si » et « snt » s'appellent maintenant « sciences »"
