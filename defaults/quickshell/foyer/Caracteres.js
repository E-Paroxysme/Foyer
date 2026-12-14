// Géré par Foyer. Emojis et caractères spéciaux pour la recherche du hub
// (taper « : » puis un mot, ou Super + ;). Chaque ligne : [caractère, mots-clés,
// nom affiché]. Les mots-clés (sans accents) servent à la recherche seulement.
// Les caractères (type "c") apparaissent aussi dans la recherche normale.
.pragma library

var caracteres = [
    ["œ", "oe e dans l o oeuf coeur soeur", "o et e liés (œ)"], ["Œ", "oe majuscule", "O et E liés, majuscule"], ["æ", "ae", "a et e liés (æ)"], ["Æ", "ae majuscule", "A et E liés, majuscule"],
    ["É", "e accent aigu majuscule e majuscule", "E accent aigu, majuscule"], ["È", "e accent grave majuscule", "E accent grave, majuscule"], ["Ê", "e circonflexe majuscule", "E accent circonflexe, majuscule"],
    ["À", "a accent grave majuscule a majuscule", "A accent grave, majuscule"], ["Ç", "c cedille majuscule", "C cédille, majuscule"], ["Ù", "u accent grave majuscule", "U accent grave, majuscule"],
    ["Ô", "o circonflexe majuscule", "O accent circonflexe, majuscule"], ["Î", "i circonflexe majuscule", "I accent circonflexe, majuscule"], ["ë", "e trema", "e tréma"], ["ï", "i trema", "i tréma"], ["ÿ", "y trema", "y tréma"],
    ["«", "guillemets ouvrant francais", "Guillemet français ouvrant"], ["»", "guillemets fermant francais", "Guillemet français fermant"], ["« »", "guillemets francais paire", "Guillemets français (paire)"],
    ["“", "guillemets anglais ouvrant", "Guillemet anglais ouvrant"], ["”", "guillemets anglais fermant", "Guillemet anglais fermant"], ["’", "apostrophe typographique", "Apostrophe typographique"],
    ["–", "tiret demi cadratin", "Tiret demi-cadratin"], ["—", "tiret cadratin long", "Tiret cadratin"], ["…", "points de suspension trois points", "Points de suspension"],
    ["€", "euro monnaie", "Euro"], ["£", "livre sterling", "Livre sterling"], ["$", "dollar", "Dollar"], ["°", "degre degres temperature", "Degré"],
    ["²", "carre exposant 2 au carre", "Exposant 2 (au carré)"], ["³", "cube exposant 3", "Exposant 3 (au cube)"], ["¹", "exposant 1", "Exposant 1"], ["⁻¹", "exposant moins un inverse", "Exposant −1 (inverse)"],
    ["½", "demi un demi moitie", "Un demi"], ["¼", "quart", "Un quart"], ["¾", "trois quarts", "Trois quarts"], ["‰", "pour mille", "Pour mille"],
    ["×", "multiplie fois multiplication", "Multiplié par"], ["÷", "divise division", "Divisé par"], ["±", "plus ou moins", "Plus ou moins"], ["≠", "different", "Différent de"],
    ["≈", "environ approximativement egal", "Environ égal à"], ["≤", "inferieur ou egal", "Inférieur ou égal à"], ["≥", "superieur ou egal", "Supérieur ou égal à"], ["∞", "infini", "Infini"],
    ["√", "racine carree", "Racine carrée"], ["π", "pi", "Pi"], ["Ω", "omega ohm resistance", "Oméga majuscule (ohm)"], ["µ", "micro mu", "Mu (micro)"], ["Δ", "delta variation", "Delta majuscule (variation)"],
    ["α", "alpha", "Alpha"], ["β", "beta", "Bêta"], ["θ", "theta angle", "Thêta"], ["λ", "lambda longueur onde", "Lambda"], ["σ", "sigma", "Sigma"], ["Σ", "somme sigma majuscule", "Sigma majuscule (somme)"],
    ["ω", "omega minuscule pulsation", "Oméga (pulsation)"], ["φ", "phi dephasage", "Phi (déphasage)"], ["η", "eta rendement", "Êta (rendement)"], ["ρ", "rho masse volumique", "Rhô (masse volumique)"], ["τ", "tau constante de temps", "Tau (constante de temps)"],
    ["∫", "integrale", "Intégrale"], ["∂", "derivee partielle", "Dérivée partielle"], ["∈", "appartient", "Appartient à"], ["∀", "pour tout", "Pour tout"], ["∃", "il existe", "Il existe"],
    ["→", "fleche droite", "Flèche vers la droite"], ["←", "fleche gauche", "Flèche vers la gauche"], ["↑", "fleche haut", "Flèche vers le haut"], ["↓", "fleche bas", "Flèche vers le bas"], ["⇒", "implique fleche double", "Implique"],
    ["⇔", "equivalent equivaut", "Équivaut à"], ["↔", "fleche double sens", "Flèche dans les deux sens"], ["•", "puce point liste", "Puce"], ["·", "point median inclusif", "Point médian"],
    ["✓", "coche valide oui", "Coche"], ["✗", "croix faux non", "Croix"], ["©", "copyright", "Copyright"], ["®", "marque deposee", "Marque déposée"], ["™", "trademark", "Trademark"],
    ["§", "paragraphe section", "Paragraphe"], ["¶", "pied de mouche", "Pied-de-mouche"], ["†", "croix obel", "Obèle (croix)"], ["№", "numero", "Numéro"], ["⌀", "diametre", "Diamètre"],
    ["←→", "fleches", "Flèches gauche et droite"], ["‽", "interrobang", "Point exclarogatif"], ["¿", "point interrogation inverse espagnol", "Point d'interrogation inversé"], ["¡", "point exclamation inverse", "Point d'exclamation inversé"],
    ["ñ", "n tilde espagnol", "n tilde"], ["ß", "eszett allemand", "Eszett (ß allemand)"], ["ü", "u trema allemand", "u tréma"], ["ö", "o trema allemand", "o tréma"], ["ä", "a trema allemand", "a tréma"]
];

var emojis = [
    ["😀", "sourire content heureux", "Visage souriant"], ["😂", "rire larmes mdr", "Rire aux larmes"], ["🤣", "mort de rire", "Mort de rire"], ["😊", "sourire timide gentil", "Sourire timide"],
    ["😉", "clin d oeil", "Clin d'œil"], ["😍", "amoureux coeur yeux", "Yeux en cœur"], ["😘", "bisou", "Bisou"], ["😎", "cool lunettes", "Lunettes de soleil"], ["🤔", "reflexion hmm pense", "Réflexion"],
    ["😅", "gene sueur ouf", "Sourire gêné, en sueur"], ["😇", "ange sage", "Ange"], ["🙂", "sourire leger", "Léger sourire"], ["🙃", "a l envers ironie", "Visage à l'envers"], ["😐", "neutre", "Visage neutre"],
    ["😴", "dodo sommeil fatigue", "Endormi"], ["😢", "triste larme", "Triste, une larme"], ["😭", "pleure", "En pleurs"], ["😡", "colere enerve", "En colère"], ["😱", "peur choc", "Cri de peur"],
    ["🤯", "explosion tete choque", "Tête qui explose"], ["🥳", "fete anniversaire", "Visage de fête"], ["🤩", "etoiles waouh", "Des étoiles plein les yeux"], ["😬", "grimace oups", "Grimace"], ["🙄", "yeux au ciel", "Yeux au ciel"],
    ["🤓", "intello geek", "Intello"], ["🤗", "calin", "Câlin"], ["🤐", "bouche cousue secret", "Bouche cousue"], ["🥲", "sourire ému", "Sourire ému"], ["😷", "malade masque", "Masque médical"],
    ["👍", "pouce ok d accord oui", "Pouce levé"], ["👎", "pouce bas non", "Pouce baissé"], ["👏", "bravo applaudir", "Applaudissements"], ["🙌", "hourra", "Mains levées"], ["🙏", "merci svp priere", "Mains jointes (merci)"],
    ["👋", "salut coucou bonjour main", "Main qui salue"], ["✌️", "paix victoire", "Victoire"], ["🤞", "croiser les doigts chance", "Doigts croisés"], ["💪", "force muscle courage", "Biceps"],
    ["👌", "parfait ok", "OK de la main"], ["👉", "doigt droite", "Doigt vers la droite"], ["👈", "doigt gauche", "Doigt vers la gauche"], ["☝️", "doigt haut attention", "Index levé"], ["✍️", "ecrire", "Main qui écrit"],
    ["❤️", "coeur amour rouge", "Cœur rouge"], ["🧡", "coeur orange", "Cœur orange"], ["💛", "coeur jaune", "Cœur jaune"], ["💚", "coeur vert", "Cœur vert"], ["💙", "coeur bleu", "Cœur bleu"],
    ["💜", "coeur violet", "Cœur violet"], ["🖤", "coeur noir", "Cœur noir"], ["💔", "coeur brise", "Cœur brisé"], ["✨", "etincelles magie", "Étincelles"], ["🔥", "feu top", "Feu"],
    ["⭐", "etoile", "Étoile"], ["🌟", "etoile brillante", "Étoile brillante"], ["⚡", "eclair electricite", "Éclair"], ["💡", "idee ampoule", "Ampoule (idée)"], ["🎉", "fete bravo confettis", "Confettis"],
    ["🎂", "gateau anniversaire", "Gâteau d'anniversaire"], ["🎁", "cadeau", "Cadeau"], ["🏆", "trophee victoire", "Trophée"], ["🥇", "medaille or premier", "Médaille d'or"], ["🎯", "cible objectif", "Cible"],
    ["✅", "valide fait coche", "Coche verte"], ["❌", "croix erreur non", "Croix rouge"], ["⚠️", "attention danger", "Attention"], ["❓", "question", "Point d'interrogation"], ["❗", "exclamation important", "Point d'exclamation"],
    ["💯", "cent parfait", "Cent sur cent"], ["🆗", "ok", "OK"], ["🔴", "rond rouge", "Rond rouge"], ["🟢", "rond vert", "Rond vert"], ["🔵", "rond bleu", "Rond bleu"], ["🟠", "rond orange", "Rond orange"],
    ["📚", "livres cours lecture", "Livres"], ["📖", "livre ouvert", "Livre ouvert"], ["📝", "note memo devoir", "Mémo"], ["✏️", "crayon", "Crayon"], ["🖊️", "stylo", "Stylo"],
    ["📏", "regle mesure", "Règle"], ["📐", "equerre geometrie", "Équerre"], ["🧮", "boulier calcul", "Boulier"], ["🔬", "microscope science", "Microscope"], ["🧪", "eprouvette chimie", "Éprouvette"],
    ["🧲", "aimant", "Aimant"], ["⚙️", "engrenage reglage mecanique", "Engrenage"], ["🔧", "cle outil", "Clé à molette"], ["🔩", "vis boulon", "Vis et écrou"], ["🛠️", "outils", "Outils"],
    ["🤖", "robot", "Robot"], ["💻", "ordinateur portable", "Ordinateur portable"], ["🖥️", "ecran ordinateur", "Écran d'ordinateur"], ["⌨️", "clavier", "Clavier"], ["🖱️", "souris", "Souris"],
    ["🔋", "batterie pile", "Batterie"], ["🔌", "prise electrique", "Prise électrique"], ["📡", "antenne satellite", "Antenne satellite"], ["📱", "telephone portable", "Téléphone portable"], ["☎️", "telephone fixe", "Téléphone fixe"],
    ["📧", "courriel mail", "Courriel"], ["📅", "calendrier date", "Calendrier"], ["📌", "punaise epingle", "Punaise"], ["📎", "trombone", "Trombone"], ["🔒", "cadenas securite", "Cadenas"],
    ["🔑", "cle mot de passe", "Clé"], ["🗂️", "classeur dossier", "Intercalaires"], ["📁", "dossier", "Dossier"], ["📊", "graphique statistiques", "Graphique en barres"], ["📈", "hausse courbe", "Courbe en hausse"],
    ["📉", "baisse", "Courbe en baisse"], ["🧠", "cerveau", "Cerveau"], ["🎓", "diplome etudiant", "Toque de diplômé"], ["🏫", "ecole college lycee", "École"], ["🚌", "bus", "Bus"],
    ["🚗", "voiture", "Voiture"], ["🚲", "velo", "Vélo"], ["✈️", "avion voyage", "Avion"], ["🚀", "fusee", "Fusée"], ["🏠", "maison", "Maison"], ["☕", "cafe pause", "Café"],
    ["🍕", "pizza", "Pizza"], ["🍫", "chocolat", "Chocolat"], ["🍎", "pomme", "Pomme"], ["🥐", "croissant", "Croissant"], ["🧀", "fromage", "Fromage"], ["🍷", "vin", "Verre de vin"],
    ["🍺", "biere", "Bière"], ["🎵", "musique note", "Note de musique"], ["🎮", "jeu manette", "Manette de jeu"], ["🎲", "de jeu societe", "Dé"], ["⚽", "foot ballon", "Ballon de foot"],
    ["☀️", "soleil beau", "Soleil"], ["🌧️", "pluie", "Pluie"], ["❄️", "neige flocon froid", "Flocon de neige"], ["🌈", "arc en ciel", "Arc-en-ciel"], ["🌙", "lune nuit", "Croissant de lune"],
    ["🌍", "terre monde planete", "Planète Terre"], ["🌱", "pousse plante ecologie", "Jeune pousse"], ["🌳", "arbre", "Arbre"], ["🌸", "fleur", "Fleur de cerisier"], ["🐱", "chat", "Chat"],
    ["🐶", "chien", "Chien"], ["🐟", "poisson aquarium", "Poisson"], ["🐢", "tortue lent", "Tortue"], ["🦄", "licorne", "Licorne"], ["👀", "yeux regarder", "Yeux"],
    ["⏰", "reveil heure", "Réveil"], ["⏳", "sablier attente", "Sablier"], ["🕐", "horloge", "Horloge"], ["🔔", "cloche notification", "Cloche"], ["📢", "annonce", "Haut-parleur (annonce)"]
];

// Recherche : mots qui commencent par la requête (déjà normalisée, sans accents).
function chercher(q, normaliser, avecEmojis, max) {
    var res = [];
    var mots = q.split(/\s+/).filter(function (m) { return m.length > 0; });
    function correspond(c) {
        // Mots-clés et nom affiché : « oeil » comme « œil », « envers » comme « l'envers »
        var n = normaliser(c[1] + " " + (c[2] || "")).split(/[\s'’(),]+/);
        return mots.every(function (m) { return n.some(function (w) { return w.indexOf(m) === 0; }); });
    }
    var sources = avecEmojis ? [emojis, caracteres] : [caracteres];
    for (var s = 0; s < sources.length; s++)
        for (var i = 0; i < sources[s].length && res.length < max; i++)
            if (mots.length === 0 || correspond(sources[s][i]))
                res.push({ car: sources[s][i][0], nom: sources[s][i][2] || sources[s][i][1], emoji: sources[s] === emojis });
    return res;
}
