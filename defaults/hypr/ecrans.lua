-- Géré par Foyer. Écran : résolution préférée, placement automatique, taille
-- adaptée à la finesse de l'écran (« auto » : 2 sur un 4K de portable).
-- Pour un écran précis, ajoute un hl.monitor({...}) dans ~/.config/foyer/perso.lua.
hl.monitor({
	output = "",
	mode = "preferred",
	position = "auto",
	scale = "auto",
})
