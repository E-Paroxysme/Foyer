#!/usr/bin/env bash
# Pastille : le nombre de non lues ne compte que les notifications encore là
# (retirée par son appli ou déjà ouverte : le « 1 » menait à une liste vide).
set -euo pipefail
cd "$(dirname "$0")/.."
carte() { printf '{"id":%s,"appName":"A","summary":"t","body":"b","actions":[]}' "$1"; }
lues="$(python3 tests/banc/banc.py braise 'prop:pastille.nonVues={"1":true,"2":true}' \
  "prop:pastille.notificationsEssai=[$(carte 1),$(carte 2),$(carte 3)]" attente:700 lire:pastille.nonLues attente:700 \
  "prop:pastille.notificationsEssai=[$(carte 2),$(carte 3)]" attente:700 lire:pastille.nonLues attente:700 \
  'prop:pastille.notificationsEssai=[]' attente:700 lire:pastille.nonLues attente:700 2>/dev/null \
  | sed -n 's/^LIRE nonLues //p' | tr '\n' ' ')"
[[ "$lues" == "2 1 0 " ]] || { echo "non lues : « $lues » au lieu de « 2 1 0 »"; exit 1; }
echo "Non lues : 2, puis 1 (une retirée), puis 0."
