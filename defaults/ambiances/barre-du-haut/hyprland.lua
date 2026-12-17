-- Ambiance « Barre du haut » : effets d'Hyprland qu'elle apporte (chargé après
-- le thème, avant ~/.config/foyer/perso.lua). Retiré dès qu'on change d'ambiance.
hl.config({
	general = {
		gaps_in = 3,
		gaps_out = 8,
	},
	decoration = {
		blur = { size = 10, passes = 3 },
	},
})
