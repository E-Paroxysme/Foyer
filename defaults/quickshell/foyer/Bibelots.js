.pragma library
// Géré par Foyer. Bibelots : les petits objets posés sur le bureau. Ici, le
// catalogue et la grille (calculs seuls, sans affichage). Essais : tests/bibelots.test.js

// taille : largeur × hauteur en cases ; mini / maxi : jusqu'où on peut tirer.
// clavier : on peut y écrire.
var CATALOGUE = {
    piles:      { nom: "Piles",      aide: "PC, téléphone, souris",       taille: [6, 5], mini: [3, 3], maxi: [10, 8] },
    ephemeride: { nom: "Éphéméride", aide: "date et prochain rendez-vous", taille: [7, 5], mini: [3, 3], maxi: [10, 6] },
    carnet:     { nom: "Carnet",     aide: "les notes du hub",            taille: [6, 5], mini: [4, 3], maxi: [14, 16], clavier: true },
    chapitres:  { nom: "Chapitres",  aide: "nouveaux chapitres",          taille: [7, 7], mini: [5, 3], maxi: [12, 16] },
    horloge:    { nom: "Horloge",    aide: "l'heure, en grand",           taille: [6, 4], mini: [4, 2], maxi: [16, 7] }
};
var ORDRE = ["piles", "ephemeride", "carnet", "chapitres", "horloge"];

// Case de référence : un bibelot est dessiné pour des cases de 50 px, puis mis
// à l'échelle de la vraie case.
var REFERENCE = 50;
var ECART = 10;                                 // vide entre deux bibelots (à 50 px)
var MARGES = { haut: 44, bas: 28, cote: 28 };   // en haut : la place d'une barre

// Grille d'un écran : les cases restent petites (42 à 56 px) quelle que soit sa
// taille ; un grand écran a donc PLUS de cases, pas des cases géantes.
function grille(largeur, hauteur) {
    const w = Math.max(200, largeur - 2 * MARGES.cote), h = Math.max(200, hauteur - MARGES.haut - MARGES.bas);
    const voulu = Math.max(42, Math.min(56, w / 38));
    const col = Math.max(1, Math.round(w / voulu));
    const pas = Math.floor(w / col);
    const lig = Math.max(1, Math.floor(h / pas));
    return { col: col, lig: lig, pas: pas, x: MARGES.cote + Math.floor((w - col * pas) / 2), y: MARGES.haut + Math.floor((h - lig * pas) / 2) };
}

function chevauche(a, b) {
    return a.x < b.x + b.l && b.x < a.x + a.l && a.y < b.y + b.h && b.y < a.y + a.h;
}
function dedans(p, g) {
    return p.x >= 0 && p.y >= 0 && p.x + p.l <= g.col && p.y + p.h <= g.lig;
}
// La place p est-elle libre (sans compter le bibelot lui-même) ?
function libre(places, p, g) {
    return dedans(p, g) && !places.some(q => q.id !== p.id && chevauche(p, q));
}

// Taille permise la plus proche
function borner(l, h, def, g) {
    const b = (v, mi, ma) => Math.max(mi, Math.min(ma, Math.round(v)));
    return [b(l, def.mini[0], Math.max(def.mini[0], Math.min(def.maxi[0], g.col))),
            b(h, def.mini[1], Math.max(def.mini[1], Math.min(def.maxi[1], g.lig)))];
}

// Place libre la plus proche de (x, y) pour une taille donnée ; null s'il n'y en a pas
function proche(places, id, x, y, l, h, g) {
    let mieux = null, dist = 1e9;
    for (let j = 0; j + h <= g.lig; j++)
        for (let i = 0; i + l <= g.col; i++) {
            const d = (i - x) * (i - x) + (j - y) * (j - y);
            const p = { id: id, x: i, y: j, l: l, h: h };
            if (d < dist && libre(places, p, g)) {
                mieux = p;
                dist = d;
            }
        }
    return mieux;
}

// Pose un nouveau bibelot : sa taille voulue, sinon sa plus petite
function poser(places, id, def, g, x, y) {
    const t = borner(def.taille[0], def.taille[1], def, g);
    const px = x === undefined ? 0 : x, py = y === undefined ? 0 : y;
    return proche(places, id, px, py, t[0], t[1], g) || proche(places, id, px, py, def.mini[0], def.mini[1], g);
}

// Rangement fait sur une autre grille (autre écran) : chacun garde sa place
// relative (ce qui était à droite reste à droite), sans se marcher dessus.
// Ce qui ne tient vraiment pas est laissé de côté, pas perdu.
function adapter(places, de, g, defs) {
    const res = [];
    for (const p of places || []) {
        const def = defs[p.id];
        if (!def)
            continue;
        const t = borner(p.l, p.h, def, g);
        const part = (v, taille, total, neuf, total2) => total - taille > 0 ? Math.round(v * (total2 - neuf) / (total - taille)) : 0;
        const meme = !de || (de[0] === g.col && de[1] === g.lig);
        const x = meme ? p.x : part(p.x, p.l, de[0], t[0], g.col), y = meme ? p.y : part(p.y, p.h, de[1], t[1], g.lig);
        const q = proche(res, p.id, x, y, t[0], t[1], g) || proche(res, p.id, x, y, def.mini[0], def.mini[1], g);
        if (q)
            res.push(q);
    }
    return res;
}

// Bibelot perso (bin/foyer-bibelots) : tailles manquantes ou farfelues réparées
function definition(b) {
    const paire = (v, d) => Array.isArray(v) && v.length === 2 && v.every(n => Number(n) >= 1) ? [Math.min(40, Math.round(v[0])), Math.min(40, Math.round(v[1]))] : d;
    const taille = paire(b.taille, [5, 3]);
    const mini = paire(b.mini, [Math.min(3, taille[0]), Math.min(2, taille[1])]);
    const maxi = paire(b.maxi, [Math.max(12, taille[0]), Math.max(12, taille[1])]);
    return { nom: b.nom || b.id, aide: b.description || "", taille: taille, mini: mini, clavier: b.clavier === true,
             maxi: [Math.max(mini[0], maxi[0]), Math.max(mini[1], maxi[1])], perso: b };
}
