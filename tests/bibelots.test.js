// Grille des bibelots (Bibelots.js) : node tests/bibelots.test.js
const fs = require("fs"), path = require("path"), assert = require("assert");
const src = fs.readFileSync(path.join(__dirname, "../defaults/quickshell/foyer/Bibelots.js"), "utf8").replace(".pragma library", "");
const B = new Function(src + "\nreturn { CATALOGUE, ORDRE, grille, chevauche, libre, borner, proche, poser, adapter, definition };")();
const sansChoc = l => l.every((a, i) => l.every((b, j) => i === j || !B.chevauche(a, b)));

// Cases petites sur tous les écrans, et grille entière dans l'écran
for (const [w, h] of [[1280, 720], [1366, 768], [1536, 864], [1920, 1080], [2560, 1440], [3840, 2160], [1080, 1920], [3440, 1440]]) {
    const g = B.grille(w, h);
    assert(g.pas >= 41 && g.pas <= 56, `${w}×${h} : case de ${g.pas}`);
    assert(g.x >= 0 && g.y >= 0 && g.x + g.col * g.pas <= w && g.y + g.lig * g.pas <= h, `${w}×${h} : grille hors écran`);
}
assert(B.grille(3840, 2160).col > B.grille(1366, 768).col, "un grand écran doit avoir plus de cases");

const g = B.grille(1920, 1080);
for (const id of B.ORDRE) {
    const d = B.CATALOGUE[id];
    assert(d.mini.every((v, i) => v <= d.taille[i] && d.taille[i] <= d.maxi[i]), id + " : tailles");
}
// Tout poser : personne sur personne
let places = [];
for (const id of B.ORDRE) {
    const p = B.poser(places, id, B.CATALOGUE[id], g);
    assert(p && B.libre(places, p, g), id);
    places.push(p);
}
assert(sansChoc(places));
// Place occupée, hors grille
assert(!B.libre(places, Object.assign({}, places[1], { x: places[0].x, y: places[0].y }), g), "place occupée acceptée");
assert(!B.libre([], { id: "a", x: g.col - 2, y: 0, l: 3, h: 1 }, g), "hors de la grille accepté");
assert(B.libre(places, places[0], g), "un bibelot ne se gêne pas lui-même");
// Tailles bornées
assert.deepStrictEqual(B.borner(99, 0, B.CATALOGUE.piles, g), [10, 3]);
// Autre écran et retour : à droite reste à droite, sans choc
const p2 = [{ id: "piles", x: 0, y: 0, l: 6, h: 5 }, { id: "chapitres", x: g.col - 7, y: g.lig - 7, l: 7, h: 7 }];
const pt = B.grille(1366, 768), a = B.adapter(p2, [g.col, g.lig], pt, B.CATALOGUE);
assert(a.length === 2 && a[0].x === 0 && a[1].x + a[1].l === pt.col && a[1].y + a[1].h === pt.lig, "coin perdu en changeant d'écran");
for (const [w, h] of [[800, 480], [1080, 1920], [3840, 2160]])
    assert(sansChoc(B.adapter(places, [g.col, g.lig], B.grille(w, h), B.CATALOGUE)), `${w}×${h} : chevauchement`);
assert.deepStrictEqual(B.adapter(p2, [g.col, g.lig], g, B.CATALOGUE), p2, "même écran : rien ne bouge");
assert.strictEqual(B.adapter([{ id: "disparu", x: 0, y: 0, l: 1, h: 1 }], null, g, B.CATALOGUE).length, 0);
// Fichier perso bancal
const d = B.definition({ id: "x", taille: ["a", 2], mini: [9, 9], maxi: [2, 2] });
assert(d.maxi[0] >= d.mini[0] && d.nom === "x");
console.log("Bibelots : grille, places, tailles, changement d'écran.");
