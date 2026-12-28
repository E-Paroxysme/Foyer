-- Géré par Foyer. Programmes lancés à l'ouverture de session.
hl.on("hyprland.start", function()
	-- Fond d'écran (remplaçable : ~/.config/foyer/fond.jpg)
	hl.exec_cmd(os.getenv("HOME") .. "/.local/share/foyer/bin/foyer-afficher-fond --sans-transition")
	-- Extensions Hyprland (barres de titre) : chargées si elles sont compilées pour cette version
	-- (après une mise à jour d'Hyprland, foyer-barres propose de les recompiler)
	hl.exec_cmd(os.getenv("HOME") .. "/.local/share/foyer/bin/foyer-barres")
	-- Hub Foyer (Quickshell)
	-- Hub : service systemd (relancé s'il plante) ; sans le service (pas encore
	-- installé), lancement direct comme avant.
	hl.exec_cmd("systemctl --user start foyer-hub.service || uwsm app -s b -- " .. os.getenv("HOME") .. "/.local/share/foyer/bin/foyer-hub")
	-- Notifications : gérées par la pastille du hub (mako ne démarre qu'en secours)
	hl.exec_cmd("uwsm app -s b -t service -- hypridle")
	-- Éclairage nocturne (horaires réglés dans le hub : ~/.config/hypr/hyprsunset.conf)
	hl.exec_cmd("uwsm app -s b -- hyprsunset")
	hl.exec_cmd("uwsm app -s b -- udiskie --no-tray")
	-- KDE Connect (liaison avec le téléphone) : démon en arrière-plan s'il est installé
	hl.exec_cmd("sh -c 'd=/usr/lib/kdeconnectd; [ -x \"$d\" ] || d=$(command -v kdeconnectd) || exit 0; exec uwsm app -s b -- \"$d\"'")
	hl.exec_cmd("systemctl --user start hyprpolkitagent")
	-- Avertissement « mémoire pleine » : démarré ici aussi, au cas où la cible
	-- graphical-session.target de systemd n'aurait pas lancé le service.
	hl.exec_cmd("systemctl --user start foyer-memoire.service")
	-- Fichiers reçus du téléphone (KDE Connect) : même raison
	hl.exec_cmd("systemctl --user start foyer-telephone.service")
	-- Démarré sur l'image de secours (menu GRUB après une panne) : prévenir
	hl.exec_cmd("sh -c 'grep -q foyer-secours /proc/cmdline && notify-send -u critical -a Foyer \"Démarrage de secours\" \"L’image de démarrage normale n’a pas fonctionné. Lance : sudo mkinitcpio -P && sync, puis redémarre.\"'")
	-- Thème des applications GTK (police, accent, curseur, boutons des fenêtres)
	hl.exec_cmd("sh " .. os.getenv("HOME") .. "/.local/state/foyer/genere/session-theme.sh")
	-- Clavier à l'écran (écrans tactiles) : prêt mais caché ; touche CLAVIER de l'atelier
	hl.exec_cmd("sh -c 'command -v wvkbd-deskintl >/dev/null && exec uwsm app -s b -- wvkbd-deskintl --hidden -L 280'")
	-- Historique du presse-papier : vidé à chaque ouverture de session, puis enregistré
	-- (sauf ce qu'un gestionnaire de mots de passe marque comme sensible). Les
	-- éléments épinglés dans le hub, eux, restent.
	hl.exec_cmd("sh -c 'cliphist wipe; exec uwsm app -s b -- wl-paste --watch " .. os.getenv("HOME") .. "/.local/share/foyer/bin/foyer-presse-papier garder'")
end)
