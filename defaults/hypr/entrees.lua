-- Géré par Foyer. Clavier, souris, pavé tactile.
hl.config({
	input = {
		kb_layout = "fr",
		kb_options = "",
		numlock_by_default = true,
		repeat_rate = 35,
		repeat_delay = 400,
		follow_mouse = true,
		touchpad = {
			natural_scroll = true,
			tap_to_click = true,
			disable_while_typing = true,
		},
	},
	cursor = {
		inactive_timeout = 5,
	},
})

-- Gestes au pavé tactile (pcall : une version d'Hyprland qui ne les connaîtrait
-- pas ne casse pas le reste de la configuration).
-- 3 doigts gauche/droite : bureau suivant ou précédent
pcall(hl.gesture, { fingers = 3, direction = "horizontal", action = "workspace" })
-- 4 doigts vers le haut : le hub ; vers le bas : toutes les fenêtres
pcall(hl.gesture, { fingers = 4, direction = "up", action = function() hl.exec_cmd("qs -c foyer ipc call hub basculer") end })
pcall(hl.gesture, { fingers = 4, direction = "down", action = function() hl.exec_cmd("qs -c foyer ipc call systeme fenetres") end })
