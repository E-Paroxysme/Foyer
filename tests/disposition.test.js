// Tests de Disposition.js (placement des modules du hub, glisser-déposer).
// Lancer : node tests/disposition.test.js
const fs = require("fs");
const path = require("path");
const assert = require("assert");
const src = fs.readFileSync(path.join(__dirname, "../defaults/quickshell/foyer/Disposition.js"), "utf8")
    .replace(".pragma library", "");
const D = new Function(src + "\nreturn { deplacer, ordre, CATALOGUE, ORDRE, ATELIER_DEFAUT, normaliser, parDefaut, placer, cible, deposer, retirer, ajouter, redimensionner, deplacerTouche, retirerTouche, ajouterTouche };")();

let ok = 0;
function test(nom, f) {
    try { f(); ok++; console.log("ok   " + nom); }
    catch (e) { console.log("ÉCHEC " + nom + "\n     " + e.message); process.exitCode = 1; }
}
const tous = d => d.rangees.flat().concat(d.tiroir).sort();

test("fichier vide : disposition par défaut complète (rétro)", () => {
    const d = D.normaliser({}, true);
    assert.deepStrictEqual(tous(d), D.ORDRE.slice().sort());
    assert.strictEqual(d.position, "centre");
    assert.deepStrictEqual(d.atelier, D.ATELIER_DEFAUT);
});
test("ancien format : widgets.musique=false range la cassette", () => {
    const d = D.normaliser({ widgets: { musique: false } }, true);
    assert.ok(d.tiroir.includes("cassette"));
    assert.ok(!d.rangees.flat().includes("cassette"));
});
test("fichier abîmé : doublons, inconnus, lignes de plus de 3, tailles hors bornes", () => {
    const d = D.normaliser({ rangees: [["entete", "x", "touches", "meteo", "radio"], ["meteo"]], tailles: { meteo: { h: 9, l: -4 } }, position: "nulle-part" }, true);
    assert.deepStrictEqual(tous(d), D.ORDRE.slice().sort());
    d.rangees.forEach(r => assert.ok(r.length <= 3));
    assert.deepStrictEqual(d.tailles.meteo, { h: 2, l: 1 });
    assert.strictEqual(d.position, "centre");
});
test("la recherche ne peut pas être rangée", () => {
    const d = D.normaliser({ rangees: [["entete"]], tiroir: ["recherche"] }, true);
    assert.ok(d.rangees.flat().includes("recherche"));
    assert.strictEqual(D.retirer(d, "recherche"), null);
});
test("liste venue de Qt (objet avec length) acceptée", () => {
    const qt = { 0: { 0: "entete", length: 1 }, length: 1 };
    const d = D.normaliser({ rangees: qt }, true);
    assert.deepStrictEqual(d.rangees[0], ["entete"]);
});
test("déposer à droite d'un module : côte à côte", () => {
    let d = D.normaliser({}, true);
    d = D.deposer(d, "meteo", "d:instruments");
    assert.ok(d.rangees.some(r => r.join() === "instruments,meteo"));
    assert.ok(!d.tiroir.includes("meteo"));
});
test("ligne pleine (3) : refus", () => {
    let d = D.normaliser({ rangees: [["entete"], ["recherche"], ["meteo", "radio", "disque"]] }, true);
    assert.strictEqual(D.deposer(d, "notes", "g:meteo"), null);
});
test("déposer entre deux lignes : seul sur sa ligne, à la bonne place", () => {
    let d = D.normaliser({ rangees: [["entete"], ["recherche"], ["touches", "meteo"]] }, true);
    d = D.deposer(d, "meteo", "l:1");
    assert.deepStrictEqual(d.rangees.slice(0, 4), [["entete"], ["meteo"], ["recherche"], ["touches"]]);
});
test("placer : largeurs selon les parts, minimum respecté, retour à la ligne si trop large", () => {
    let d = D.normaliser({ rangees: [["instruments", "meteo"], ["calendrier", "notes", "disque"]], tailles: { instruments: { h: 1, l: 2 } } }, true);
    const h = { instruments: 150, meteo: 110, calendrier: 200, notes: 150, disque: 90 };
    const g = D.placer(d, 704, h, 18, 1);
    assert.ok(g.places.instruments.w > g.places.meteo.w * 1.5);
    assert.strictEqual(g.places.instruments.y, g.places.meteo.y);
    const g2 = D.placer(d, 500, h, 18, 1);
    assert.ok(g2.places.disque.y > g2.places.calendrier.y, "le 3e module passe à la ligne");
    Object.values(g2.places).forEach(p => assert.ok(p.x + p.w <= 500 + 0.01));
});
test("placer : un module de hauteur 0 (lecteur sans musique) est sauté", () => {
    const d = D.normaliser({ rangees: [["cassette", "meteo"]] }, true);
    const g = D.placer(d, 700, { cassette: 0, meteo: 100 }, 18, 1);
    assert.ok(!g.places.cassette);
    assert.strictEqual(g.places.meteo.w, 700);
});
test("cible : bord gauche d'un module → g:, haut → nouvelle ligne", () => {
    const d = D.normaliser({ rangees: [["entete"], ["meteo"]] }, true);
    const g = D.placer(d, 700, { entete: 80, meteo: 120 }, 18, 1);
    const p = g.places.meteo;
    assert.strictEqual(D.cible(d, g, "radio", p.x + 20, p.y + 60, 18).zone, "g:meteo");
    assert.strictEqual(D.cible(d, g, "radio", p.x + 680, p.y + 60, 18).zone, "d:meteo");
    assert.strictEqual(D.cible(d, g, "radio", p.x + 20, p.y + 3, 18).zone, "l:" + p.rangee);
});
test("deux colonnes (position large) : en-tête et recherche en haut sur toute la largeur", () => {
    const d = D.normaliser({}, true);
    const h = {}; D.ORDRE.forEach(id => h[id] = 100);
    const g = D.placer(d, 1300, h, 18, 2);
    assert.strictEqual(g.places.entete.w, 1300);
    assert.ok(g.places.fenetres.x > 600, "la seconde colonne est utilisée");
});
test("atelier : réordonner, retirer, ajouter", () => {
    let d = D.normaliser({ atelier: ["mixeur", "radio", "inconnue", "radio"] }, true);
    assert.deepStrictEqual(d.atelier, ["mixeur", "radio"]);
    d = D.deplacerTouche(d, 0, 1); assert.deepStrictEqual(d.atelier, ["radio", "mixeur"]);
    d = D.ajouterTouche(d, "capture"); assert.deepStrictEqual(d.atelier, ["radio", "mixeur", "capture"]);
    d = D.retirerTouche(d, 0); assert.deepStrictEqual(d.atelier, ["mixeur", "capture"]);
});
test("clavier : déplacer un module d'un cran", () => {
    let d = D.normaliser({ rangees: [["entete"], ["recherche"], ["meteo", "radio"], ["touches"]] }, true);
    assert.deepStrictEqual(D.deplacer(d, "meteo", "d").rangees[2], ["radio", "meteo"]);
    assert.strictEqual(D.deplacer(d, "meteo", "g"), null);
    const h = D.deplacer(d, "radio", "h").rangees;
    assert.deepStrictEqual(h.slice(2, 4), [["radio"], ["meteo"]]);
    const b = D.deplacer(d, "touches", "h").rangees;
    assert.deepStrictEqual(b.slice(2, 4), [["touches"], ["meteo", "radio"]]);
    assert.strictEqual(D.deplacer(d, "entete", "h"), null);
    assert.deepStrictEqual(D.ordre(d).slice(0, 4), ["entete", "recherche", "meteo", "radio"]);
});
console.log(`\n${ok} test(s) réussi(s)`);
