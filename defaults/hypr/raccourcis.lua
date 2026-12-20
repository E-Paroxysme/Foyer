-- Géré par Foyer. Raccourcis de base (clavier AZERTY).
-- Ajoute ou remplace des raccourcis dans ~/.config/foyer/perso.lua.

-- Raccourcis changés dans Réglages › Souris et clavier : table { ["SUPER + W"] =
-- "SUPER + G" } écrite par « foyer-reglages raccourci » dans
-- ~/.config/hypr/raccourcis-perso.lua. Pendant ce fichier, hl.bind passe par
-- elle (rétabli tout en bas) ; une combinaison absente garde celle d'origine.
local hl_bind = hl.bind
do
	local ok, perso = pcall(dofile, os.getenv("HOME") .. "/.config/hypr/raccourcis-perso.lua")
	if ok and type(perso) == "table" then
		hl.bind = function(touches, ...)
			return hl_bind(perso[touches] or touches, ...)
		end
	end
end

-- Lancements : bin/foyer-lancer (uwsm-app si son démon répond, sinon uwsm app)
local lancer = os.getenv("HOME") .. "/.local/share/foyer/bin/foyer-lancer"
local terminal = lancer .. " -- foot"
-- Raccourcis du hub : appel direct (raccourci global de Quickshell, shell.qml),
-- sans lancer « qs ipc call » à chaque appui (~100 ms de gagnés). Pour Super
-- (au relâchement), Hyprland n'envoie que « relâché » : le hub écoute les deux.
local function foyer(nom) return hl.dsp.global("foyer:" .. nom) end
local lanceur = "uwsm app -- fuzzel" -- lanceur de secours, si le hub ne répond pas
-- LibreWolf natif s'il est installé (petites configurations), sinon la version Flatpak
local navigateur = lancer .. " -- sh -c 'command -v librewolf >/dev/null && exec librewolf || exec flatpak run io.gitlab.librewolf-community'"
local fichiers = lancer .. " -- nautilus"

-- Super seul (au relâchement) : ouvre ou ferme le hub.
-- Super + Espace : lanceur de secours (fuzzel), utile si le hub ne répond pas.
hl.bind("SUPER + SUPER_L", foyer("hub"), { release = true })
hl.bind("SUPER + SPACE", hl.dsp.exec_cmd(lanceur))
-- Dictée (Handy, s'il est installé) : maintenir Ctrl+Espace pour parler, le
-- texte part au relâchement. Sous Wayland, Handy ne capte pas lui-même de
-- raccourci global : Hyprland lui envoie SIGUSR2 (« basculer l'écoute », ne
-- termine pas l'appli), à l'appui puis au relâchement. Sans Handy, rien.
-- Ctrl+Espace est pris partout (plus d'autocomplétion Ctrl+Espace).
local basculerDictee = hl.dsp.exec_cmd("pkill -USR2 -n handy")
local dicteeEnCours = false
hl.bind("CTRL + SPACE", function()
  if not dicteeEnCours then
    dicteeEnCours = true
    hl.dispatch(basculerDictee)
  end
end)
-- Fin de la dictée au relâchement, quel que soit l'ordre des doigts :
--  - Espace lâché avant Ctrl : relâchement de « CTRL + SPACE » ;
--  - Ctrl lâché avant Espace : relâchement d'Espace seul (ignore_mods).
-- Les deux appellent la même fonction, qui ne bascule qu'une fois. Le
-- relâchement d'Espace est laissé à l'appli (non_consuming) et ne fait rien hors
-- dictée : une variable Lua, aucun programme lancé à chaque espace tapée.
local function finDictee()
  if dicteeEnCours then
    dicteeEnCours = false
    hl.dispatch(basculerDictee)
  end
end
hl.bind("CTRL + SPACE", finDictee, { release = true, non_consuming = true })
hl.bind("SPACE", finDictee, { release = true, ignore_mods = true, non_consuming = true })

hl.bind("SUPER + RETURN", hl.dsp.exec_cmd(terminal))
hl.bind("SUPER + B", hl.dsp.exec_cmd(navigateur))
hl.bind("SUPER + E", hl.dsp.exec_cmd(fichiers))
-- Modifier le hub (mode édition : glisser les modules, tailles, position)
hl.bind("SUPER + SHIFT + E", foyer("modifier"))
hl.bind("SUPER + Q", hl.dsp.window.close())
-- Fenêtre bloquée : Super + Ctrl + Q la ferme de force (comme « Forcer à quitter »)
hl.bind("SUPER + CTRL + Q", hl.dsp.window.kill())
-- Ctrl + Alt + Suppr : verrouiller, se déconnecter, éteindre, gestionnaire de tâches
hl.bind("CTRL + ALT + Delete", hl.dsp.exec_cmd("qs -c foyer ipc call systeme securite"))
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd("qs -c foyer ipc call systeme taches"))
-- Super + W : toutes les fenêtres du bureau en vignettes
hl.bind("SUPER + W", foyer("fenetres"))
-- Super + Ctrl + Espace : carrousel des fonds d'écran
hl.bind("SUPER + CTRL + SPACE", foyer("fonds"))
hl.bind("SUPER + F", hl.dsp.window.float({ action = "toggle" }))
-- Bureau entier : fenêtres en tuiles ou flottantes (bin/foyer-bureaux)
hl.bind("SUPER + T", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/share/foyer/bin/foyer-bureaux basculer --notifier"))
hl.bind("SUPER + L", hl.dsp.exec_cmd("loginctl lock-session"))
-- Presse-papier : historique et textes épinglés dans le hub (fuzzel si le hub ne répond pas)
hl.bind("SUPER + V", hl.dsp.exec_cmd("qs -c foyer ipc call hub pressePapier || (cliphist list | fuzzel --dmenu | cliphist decode | wl-copy)"))

-- Super + P : choix d'affichage pour le vidéoprojecteur (rappuyer pour changer)
hl.bind("SUPER + P", foyer("projection"))
-- Présentation : écran noir et image figée au projecteur, loupe (zoom autour du pointeur)
hl.bind("SUPER + ALT + B", hl.dsp.exec_cmd("qs -c foyer ipc call presentation noir"))
hl.bind("SUPER + ALT + F", hl.dsp.exec_cmd("qs -c foyer ipc call presentation figer"))
hl.bind("SUPER + ALT + Z", hl.dsp.exec_cmd("qs -c foyer ipc call presentation loupe"))
hl.bind("SUPER + ALT + plus", hl.dsp.exec_cmd("qs -c foyer ipc call presentation loupePlus"))
hl.bind("SUPER + ALT + equal", hl.dsp.exec_cmd("qs -c foyer ipc call presentation loupePlus"))
hl.bind("SUPER + ALT + minus", hl.dsp.exec_cmd("qs -c foyer ipc call presentation loupeMoins"))
hl.bind("SUPER + ALT + mouse_up", hl.dsp.exec_cmd("qs -c foyer ipc call presentation loupePlus"))
hl.bind("SUPER + ALT + mouse_down", hl.dsp.exec_cmd("qs -c foyer ipc call presentation loupeMoins"))
-- Enregistrement de l'écran (dans Vidéos/Enregistrements) : Super + Alt + R pour
-- l'écran entier, Super + Alt + Maj + R pour une zone ; le même raccourci arrête.
hl.bind("SUPER + ALT + R", hl.dsp.exec_cmd("qs -c foyer ipc call pastille enregistrer"))
hl.bind("SUPER + ALT + SHIFT + R", hl.dsp.exec_cmd("qs -c foyer ipc call pastille enregistrerZone"))
-- Super + . : emojis et caractères spéciaux (ouvre le hub en mode « : »)
hl.bind("SUPER + period", foyer("caracteres"))
hl.bind("SUPER + semicolon", foyer("caracteres"))

-- Captures d'écran (dans le dossier Images)
-- Impr. écran : zone à choisir (Échap = tout l'écran) ; Maj : tout l'écran ;
-- Super + Maj + S pour les claviers sans touche Impr. écran (comme sous Windows).
local capture = os.getenv("HOME") .. "/.local/share/foyer/bin/foyer-capture"
hl.bind("Print", hl.dsp.exec_cmd(capture))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd(capture .. " ecran"))
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd(capture))
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd(capture .. " texte"))

-- Déplacement entre fenêtres
hl.bind("SUPER + left", hl.dsp.focus({ direction = "left" }))
hl.bind("SUPER + right", hl.dsp.focus({ direction = "right" }))
hl.bind("SUPER + up", hl.dsp.focus({ direction = "up" }))
hl.bind("SUPER + down", hl.dsp.focus({ direction = "down" }))
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Bureaux 1 à 10 : la rangée des chiffres, repérée par la position des touches
-- (code:10 à code:19) pour marcher avec tous les claviers (AZERTY, QWERTY…).
-- Si cette forme n'est pas acceptée : noms des touches AZERTY et chiffres.
local azerty = {
	"ampersand", "eacute", "quotedbl", "apostrophe", "parenleft",
	"minus", "egrave", "underscore", "ccedilla", "agrave",
}
for i = 1, 10 do
	local code = "code:" .. (9 + i)
	if not pcall(hl.bind, "SUPER + " .. code, hl.dsp.focus({ workspace = i })) then
		for _, touche in ipairs({ azerty[i], tostring(i % 10) }) do
			pcall(hl.bind, "SUPER + " .. touche, hl.dsp.focus({ workspace = i }))
			pcall(hl.bind, "SUPER + SHIFT + " .. touche, hl.dsp.window.move({ workspace = i }))
		end
	else
		pcall(hl.bind, "SUPER + SHIFT + " .. code, hl.dsp.window.move({ workspace = i }))
	end
end

-- Bureau précédent / suivant (Super + Ctrl + flèches, ou Super + molette)
hl.bind("SUPER + CTRL + left", hl.dsp.focus({ workspace = "r-1" }))
hl.bind("SUPER + CTRL + right", hl.dsp.focus({ workspace = "r+1" }))
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
-- Alt + Tab : fenêtre suivante du bureau actuel, en boucle (après la dernière,
-- on revient à la première). Les fenêtres réduites ne font pas partie du tour.
-- Super + Tab : bureau suivant parmi ceux qui existent, en boucle aussi.
-- Une seule fenêtre (ou aucune) sur le bureau : Alt + Tab passe au bureau suivant.
-- Écrit pour résister à un changement de l'API Lua d'Hyprland : si le nombre de
-- fenêtres n'est pas lisible, on fait comme s'il y en avait plusieurs. Une
-- erreur dans un raccourci Lua est silencieuse (le raccourci ne fait plus
-- rien) : on la note dans le journal (journalctl -t foyer).
local function fenetresDuBureau()
	local ok, bureau = pcall(hl.get_active_workspace)
	if not ok or type(bureau) ~= "table" then return 2 end
	local n = bureau.windows
	if type(n) == "table" then n = #n end
	return type(n) == "number" and n or 2
end
hl.bind("ALT + TAB", function()
	if fenetresDuBureau() <= 1 then
		pcall(function() hl.dispatch(hl.dsp.focus({ workspace = "e+1" })) end)
		return
	end
	-- cycle_next attend une table d'options (même vide) dans les versions
	-- récentes ; sans argument, on essaie encore pour les plus anciennes.
	local ok, err = pcall(function() hl.dispatch(hl.dsp.window.cycle_next({})) end)
	if not ok then
		ok, err = pcall(function() hl.dispatch(hl.dsp.window.cycle_next()) end)
	end
	if ok then
		pcall(function() hl.dispatch(hl.dsp.window.bring_to_top()) end)
	end
	if not ok then
		hl.exec_cmd("logger -t foyer " .. string.format("%q", "Alt+Tab : " .. tostring(err)))
	end
end)
hl.bind("SUPER + TAB", hl.dsp.focus({ workspace = "e+1" }))
-- Emmener la fenêtre sur le bureau d'à côté
hl.bind("SUPER + CTRL + SHIFT + left", hl.dsp.window.move({ workspace = "r-1" }))
hl.bind("SUPER + CTRL + SHIFT + right", hl.dsp.window.move({ workspace = "r+1" }))

-- Touches multimédia
-- Volume : le PC, ou les enceintes Sonos pendant une diffusion (bin/foyer-volume)
local volume = os.getenv("HOME") .. "/.local/share/foyer/bin/foyer-volume"
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(volume .. " +5"))
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(volume .. " -5"))
hl.bind("XF86AudioMute", hl.dsp.exec_cmd(volume .. " muet"))
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("pamixer --default-source -t"))
-- Luminosité : la pastille affiche le niveau
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("sh -c '$HOME/.local/share/foyer/bin/foyer-luminosite -q set +5%; qs -c foyer ipc call pastille luminosite'"))
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("sh -c '$HOME/.local/share/foyer/bin/foyer-luminosite -q set 5%-; qs -c foyer ipc call pastille luminosite'"))
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"))
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"))

-- Terminal déroulant : Super+² (la touche sous Échap, quel que soit le clavier).
-- Il descend du haut de l'écran et remonte à la même touche (bin/foyer-deroulant).
local deroulant = hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/share/foyer/bin/foyer-deroulant")
if not pcall(hl.bind, "SUPER + code:49", deroulant) then
	pcall(hl.bind, "SUPER + twosuperior", deroulant)
	pcall(hl.bind, "SUPER + grave", deroulant)
end
pcall(hl.window_rule, {
	name = "foyer-deroulant",
	match = { class = "^foyer-deroulant$" },
	workspace = "special:deroulant",
})

-- Demandes de mot de passe (polkit) : au centre, au premier plan, sur tous les
-- bureaux, et le clavier va dedans tout de suite.
pcall(hl.window_rule, {
	name = "foyer-mot-de-passe",
	match = { class = "^(hyprpolkitagent|org\\.hyprland\\.polkitagent|polkit-gnome-authentication-agent-1|org\\.kde\\.polkit-kde-authentication-agent-1)$" },
	float = true,
	center = true,
	pin = true,
	stay_focused = true,
})

-- Fin des raccourcis de Foyer : hl.bind redevient celui d'Hyprland.
hl.bind = hl_bind
