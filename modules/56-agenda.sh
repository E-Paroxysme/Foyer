#!/usr/bin/env bash
# Agenda du hub : dossier des événements, configuration de khal / vdirsyncer,
# synchronisation toutes les 15 minutes et rappels dans la pastille. Aussi le
# minuteur des nouveaux chapitres (même famille : un service qui va chercher).
set -euo pipefail
source "$FOYER_DIR/modules/commun.sh"

info "Agenda : événements et agendas branchés"
for u in foyer-agenda-sync.service foyer-agenda-sync.timer foyer-agenda-rappels.service foyer-agenda-rappels.timer; do
  deposer "$FOYER_DIR/defaults/systemd/$u" "$FOYER_CONFIG/systemd/user/$u"
done
"$FOYER_DIR/bin/foyer-agenda" regenerer || avertir "Configuration de l'agenda non générée."
if systemctl --user daemon-reload 2>/dev/null; then
  systemctl --user enable --now foyer-agenda-sync.timer foyer-agenda-rappels.timer >/dev/null 2>&1 \
    || avertir "Minuteries de l'agenda non activées."
else
  avertir "Session utilisateur indisponible : minuteries de l'agenda activées à la prochaine mise à jour."
fi

# Fichiers reçus du téléphone (KDE Connect ne prévient que sous Plasma)
info "Téléphone : notification des fichiers reçus"
deposer "$FOYER_DIR/defaults/systemd/foyer-telephone.service" "$FOYER_CONFIG/systemd/user/foyer-telephone.service"
if systemctl --user daemon-reload 2>/dev/null; then
  systemctl --user enable foyer-telephone.service >/dev/null 2>&1 || avertir "Notification des fichiers reçus non activée."
  systemctl --user restart foyer-telephone.service >/dev/null 2>&1 || true
fi

# Nouveaux chapitres (bin/foyer-chapitres) : le minuteur n'est actif que si
# l'élément l'est (Réglages › Hub et bureaux, ou clic droit sur la carte).
info "Nouveaux chapitres et bibelots"
"$FOYER_DIR/bin/foyer-bibelots" recharger || avertir "Bibelots perso non relus."
for u in foyer-chapitres.service foyer-chapitres.timer; do
  deposer "$FOYER_DIR/defaults/systemd/$u" "$FOYER_CONFIG/systemd/user/$u"
done
"$FOYER_DIR/bin/foyer-chapitres" migrer || avertir "Données des chapitres non mises à jour."
if [[ "$(jq -r '.actif // false' "$FOYER_CONFIG/foyer/chapitres.json" 2>/dev/null)" == "true" ]]; then
  systemctl --user daemon-reload 2>/dev/null && systemctl --user enable --now foyer-chapitres.timer >/dev/null 2>&1 \
    || avertir "Minuteur des nouveaux chapitres non activé."
fi
