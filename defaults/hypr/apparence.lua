-- Géré par Foyer. Apparence de base. Couleurs, bordures, espaces et arrondis
-- viennent du thème (theme.lua, chargé juste après, a le dernier mot).
hl.config({
	general = {
		gaps_in = 4,
		gaps_out = 8,
		border_size = 2,
		col = {
			active_border = "rgb(e8875a)", -- braise
			inactive_border = "rgb(3a3a44)",
		},
	},
	decoration = {
		rounding = 10,
		active_opacity = 1.0,
		inactive_opacity = 0.95,
		blur = {
			enabled = true,
			size = 6,
			passes = 2,
		},
		shadow = {
			enabled = true,
			range = 12,
		},
	},
	animations = {
		enabled = true,
	},
})

-- Animations : courtes et sans rebond, pour que tout paraisse réactif sur un
-- portable. Le hub et la pastille ont leurs propres animations (QML) : les
-- couches (layers) n'ont donc qu'un fondu très bref, sinon deux animations
-- s'enchaînent et l'ouverture du hub paraît lente.
-- Le nom de la courbe passe par « bezier = … » : c'est ce qu'attend Hyprland
-- 0.55/0.56 (« curve = … » y est accepté sans erreur immédiate, puis refusé à la
-- vérification de la config : « bezier or spring is required »).
local function courbe(nom, x0, y0, x1, y1)
	pcall(hl.curve, nom, { type = "bezier", points = { { x0, y0 }, { x1, y1 } } })
end
local function anim(feuille, vitesse, nom, style)
	-- 0.55/0.56 lisent « bezier », les versions suivantes « curve » : on donne les deux.
	pcall(hl.animation, { leaf = feuille, enabled = true, speed = vitesse, bezier = nom, curve = nom, style = style })
end
if hl.curve and hl.animation then
	courbe("foyer_vif", 0.05, 0.9, 0.1, 1.0) -- démarre vite, se pose en douceur
	courbe("foyer_doux", 0.25, 1.0, 0.5, 1.0)
	courbe("foyer_lineaire", 0.0, 0.0, 1.0, 1.0)
	anim("windowsIn", 3.5, "foyer_vif", "popin 90%")
	anim("windowsOut", 2.0, "foyer_doux", "popin 90%")
	anim("windowsMove", 3.0, "foyer_vif")
	anim("fade", 2.5, "foyer_doux")
	anim("layers", 1.5, "foyer_doux", "fade")
	anim("workspaces", 3.5, "foyer_vif", "slide")
	anim("specialWorkspace", 3.0, "foyer_vif", "slidevert")
	anim("border", 4.0, "foyer_lineaire")
	pcall(hl.animation, { leaf = "borderangle", enabled = false })
end
