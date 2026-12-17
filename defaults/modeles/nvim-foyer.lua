-- Géré par Foyer : produit par « foyer theme » à partir du thème (ne pas modifier).
-- Couleurs de Neovim aux couleurs du bureau : « :colorscheme foyer ».
vim.cmd("highlight clear")
vim.g.colors_name = "foyer"
vim.o.background = "@@nvim.fond@@"
local c = {
	fond = "@@couleurs.fondTerminal@@", texte = "@@couleurs.texte@@", accent = "@@couleurs.accent@@",
	accentTexte = "@@couleurs.accentTexte@@", selection = "@@couleurs.accent@@", surSelection = "@@couleurs.surAccent@@", panneau = "@@couleurs.panneau@@",
	discret = "@@terminal.b0@@", noir = "@@terminal.r0@@", rouge = "@@terminal.r1@@", vert = "@@terminal.r2@@",
	jaune = "@@terminal.r3@@", bleu = "@@terminal.r4@@", magenta = "@@terminal.r5@@", cyan = "@@terminal.r6@@",
	blanc = "@@terminal.r7@@",
}
local h = function(groupe, o) vim.api.nvim_set_hl(0, groupe, o) end
-- Fond transparent : celui du terminal (et sa transparence) reste visible.
h("Normal", { fg = c.texte })
h("NormalFloat", { fg = c.texte, bg = c.panneau })
h("FloatBorder", { fg = c.discret, bg = c.panneau })
h("Comment", { fg = c.discret, italic = true })
h("Constant", { fg = c.magenta })
h("String", { fg = c.vert })
h("Character", { fg = c.vert })
h("Number", { fg = c.magenta })
h("Boolean", { fg = c.magenta })
h("Identifier", { fg = c.texte })
h("Function", { fg = c.bleu })
h("Statement", { fg = c.accentTexte })
h("Keyword", { fg = c.accentTexte })
h("Operator", { fg = c.blanc })
h("PreProc", { fg = c.jaune })
h("Type", { fg = c.cyan })
h("Special", { fg = c.jaune })
h("Delimiter", { fg = c.blanc })
h("Error", { fg = c.rouge })
h("Todo", { fg = c.fond, bg = c.jaune, bold = true })
h("Visual", { fg = c.surSelection, bg = c.selection })
h("Search", { fg = c.fond, bg = c.jaune })
h("IncSearch", { fg = c.surSelection, bg = c.accent })
h("CursorLine", { bg = c.panneau })
h("CursorLineNr", { fg = c.accentTexte, bold = true })
h("LineNr", { fg = c.discret })
h("SignColumn", {})
h("StatusLine", { fg = c.texte, bg = c.panneau })
h("StatusLineNC", { fg = c.discret, bg = c.panneau })
h("WinSeparator", { fg = c.discret })
h("Pmenu", { fg = c.texte, bg = c.panneau })
h("PmenuSel", { fg = c.surSelection, bg = c.accent })
h("MatchParen", { fg = c.accentTexte, bold = true })
h("DiagnosticError", { fg = c.rouge })
h("DiagnosticWarn", { fg = c.jaune })
h("DiagnosticInfo", { fg = c.bleu })
h("DiagnosticHint", { fg = c.cyan })
h("DiffAdd", { fg = c.vert })
h("DiffChange", { fg = c.jaune })
h("DiffDelete", { fg = c.rouge })
