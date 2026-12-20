// Géré par Foyer. Disposition du hub en modules : lignes de 1 à 3 modules
// côte à côte, tailles par crans, tiroir des modules rangés, position du hub.
// Fonctions pures (testables hors de Quickshell) ; Hub.qml s'en sert pour
// placer les modules et pour le mode édition (glisser-déposer).
//
// disposition.json :
//   "rangees": [["entete"], ["recherche"], ["cassette", "meteo"], …]
//   "tiroir":  ["radio", "notes"]
//   "tailles": { "cassette": { "h": 0, "l": 2 } }   h : 0 petit, 1 normal, 2 grand ; l : part de la ligne (1 à 3)
//   "position": "centre" | "gauche" | "droite" | "store" | "large"
.pragma library

var CATALOGUE = {
    entete:      { nom: "EN-TÊTE",      aide: "heure, date, batterie",     min: 380, variantes: ["heure seule", "heure, date, batterie", "grande horloge"] },
    recherche:   { nom: "RECHERCHE",    aide: "applis, réglages, fichiers", min: 280, fixe: true, variantes: ["barre fine", "barre", "grande barre"] },
    touches:     { nom: "TOUCHES",      aide: "applis épinglées",          min: 300, variantes: ["petites touches", "touches", "grandes touches avec noms"] },
    cassette:    { nom: "MUSIQUE",      aide: "lecteur, volume",           min: 300, variantes: ["afficheur et lecture seulement", "lecteur complet", "grand lecteur"] },
    instruments: { nom: "INSTRUMENTS",  aide: "vumètres, mémoire",         min: 300, variantes: ["mini-vumètres", "vumètres et mémoire", "grands cadrans"] },
    bas:         { nom: "ATELIER",      aide: "mixeur, radio, calcul…",    min: 300, variantes: ["icônes seules", "touches", "grandes touches"] },
    bureaux:     { nom: "BUREAUX",      aide: "applications, bureaux",     min: 300, variantes: ["bureaux seuls", "applications et bureaux", "grandes touches"] },
    fenetres:    { nom: "FENÊTRES",     aide: "fenêtres ouvertes",         min: 240, variantes: ["icônes seulement", "liste des fenêtres", "vignettes des fenêtres"] },
    calendrier:  { nom: "CALENDRIER",   aide: "mois et rendez-vous",       min: 220, variantes: ["date et prochain rendez-vous", "le mois", "le mois et les rendez-vous"] },
    meteo:       { nom: "MÉTÉO",        aide: "aujourd'hui et 4 jours",    min: 170, variantes: ["icône et température", "aujourd'hui et 4 jours", "heure par heure"] },
    radio:       { nom: "RADIO",        aide: "stations",                  min: 200, variantes: ["station et lecture", "cadran et stations", "liste des stations"] },
    disque:      { nom: "DISQUE",       aide: "espace libre",              min: 160, variantes: ["une ligne", "bargraphe", "chaque disque"] },
    notes:       { nom: "NOTES",        aide: "pense-bête",                min: 170, variantes: ["quelques lignes", "notes", "grande page"] },
    mixeur:      { nom: "MIXEUR",       aide: "volume par appli",          min: 200, variantes: ["sortie et micro", "une ligne par appli", "grandes tranches"] },
    rapides:     { nom: "RÉGLAGES RAPIDES", aide: "wi-fi, bluetooth, ne pas déranger", min: 240, variantes: ["icônes seules", "icône et nom", "icône, nom et état"] },
    chapitres:   { nom: "CHAPITRES",    aide: "nouveaux chapitres",        min: 220, variantes: ["une ligne", "trois vignettes", "liste"] }
};
var ORDRE = ["entete", "recherche", "touches", "cassette", "instruments", "bas", "bureaux", "fenetres",
             "calendrier", "meteo", "radio", "disque", "notes", "mixeur", "rapides", "chapitres"];
// Touches du module « atelier » : celles qu'on peut choisir, et celles d'origine.
var ATELIER_TOUTES = ["mixeur", "radio", "calculatrice", "meteo", "envoi", "fenetres", "logitheque",
                      "applications", "capture", "calendrier", "reglages", "verrou", "clavier", "pressepapier"];
var ATELIER_DEFAUT = ["mixeur", "radio", "calculatrice", "meteo", "envoi", "fenetres", "logitheque"];
var POSITIONS = ["centre", "gauche", "droite", "store", "large"];
var FL = [0.6, 1, 1.15];       // largeur minimale selon le cran de hauteur
var MAX_PAR_LIGNE = 3;

function parDefaut(retro) {
    if (retro)
        return { rangees: [["entete"], ["recherche"], ["touches"], ["cassette"], ["instruments"], ["bas"], ["bureaux"], ["fenetres"]],
                 tiroir: ["calendrier", "meteo", "radio", "disque", "notes", "mixeur", "rapides", "chapitres"], tailles: {}, position: "centre" };
    return { rangees: [["entete"], ["recherche"], ["touches"], ["cassette"], ["bureaux"], ["fenetres"]],
             tiroir: ["meteo", "calendrier", "instruments", "bas", "radio", "disque", "notes", "mixeur", "rapides", "chapitres"], tailles: {}, position: "centre" };
}

function copie(o) { return JSON.parse(JSON.stringify(o)); }

// Tableau JS, même pour une liste venue de Qt (QVariantList) ; sinon null.
function liste(x) {
    if (Array.isArray(x)) return x;
    if (x && typeof x === "object" && typeof x.length === "number") return Array.prototype.slice.call(x);
    return null;
}

// Lit disposition.json (même ancien, avec seulement « widgets ») et rend une
// disposition complète et sûre : chaque module une seule fois, 3 par ligne au plus.
function normaliser(d, retro) {
    d = d || {};
    var base = parDefaut(retro);
    var rangees, tiroir;
    if (liste(d.rangees)) {
        rangees = liste(d.rangees).map(liste).filter(function (r) { return r; }).map(function (r) { return r.slice(); });
        tiroir = liste(d.tiroir) ? liste(d.tiroir).slice() : [];
    } else {
        // Ancien format : les cases « widgets » rangent des modules dans le tiroir.
        rangees = base.rangees;
        tiroir = base.tiroir.slice();
        var w = d.widgets || {};
        var anciens = { musique: "cassette", fenetres: "fenetres", instruments: "instruments" };
        for (var k in anciens) {
            if (w[k] === false) {
                rangees = sans(rangees, anciens[k]);
                tiroir.push(anciens[k]);
            }
        }
    }
    var vus = {};
    var propres = [];
    rangees.forEach(function (r) {
        var ligne = [];
        r.forEach(function (id) {
            if (CATALOGUE[id] && !vus[id] && ligne.length < MAX_PAR_LIGNE) {
                vus[id] = true;
                ligne.push(id);
            }
        });
        if (ligne.length) propres.push(ligne);
    });
    var t = [];
    tiroir.forEach(function (id) {
        if (CATALOGUE[id] && !vus[id]) { vus[id] = true; t.push(id); }
    });
    ORDRE.forEach(function (id) {
        if (!vus[id]) t.push(id);
    });
    // La recherche ne se range pas : sans elle, plus de clavier dans le hub.
    var i = t.indexOf("recherche");
    if (i >= 0) {
        t.splice(i, 1);
        propres.splice(Math.min(1, propres.length), 0, ["recherche"]);
    }
    var tailles = {};
    var src = d.tailles || {};
    for (var id in src) {
        if (!CATALOGUE[id]) continue;
        var h = Math.round(Number(src[id].h)), l = Math.round(Number(src[id].l));
        tailles[id] = { h: isNaN(h) ? 1 : Math.max(0, Math.min(2, h)), l: isNaN(l) ? 1 : Math.max(1, Math.min(3, l)) };
    }
    var atelier = liste(d.atelier) ? liste(d.atelier).filter(function (id, i, l) {
        return ATELIER_TOUTES.indexOf(id) >= 0 && l.indexOf(id) === i;
    }) : ATELIER_DEFAUT.slice();
    return { rangees: propres, tiroir: t, tailles: tailles, atelier: atelier,
             position: POSITIONS.indexOf(d.position) >= 0 ? d.position : "centre" };
}

function taille(tailles, id) {
    var t = (tailles || {})[id] || {};
    return { h: t.h === undefined ? 1 : t.h, l: t.l === undefined ? 1 : t.l };
}

function largeurMin(id, tailles) {
    return Math.round(CATALOGUE[id].min * FL[taille(tailles, id).h]);
}

// --- Opérations du mode édition (rendent une nouvelle disposition, ou null) ---
function sans(rangees, id) {
    return rangees.map(function (r) { return r.filter(function (x) { return x !== id; }); })
                  .filter(function (r) { return r.length; });
}

// Pose « id » à côté de « voisin » (avant ou après) : refusé si la ligne est pleine.
function aCote(disp, id, voisin, apres) {
    if (id === voisin) return null;
    var n = copie(disp);
    var r0 = n.rangees.findIndex(function (r) { return r.indexOf(voisin) >= 0; });
    if (r0 < 0) return null;
    var dejaLa = n.rangees[r0].indexOf(id) >= 0;
    if (!dejaLa && n.rangees[r0].length >= MAX_PAR_LIGNE) return null;
    n.rangees = sans(n.rangees, id);
    var i = n.rangees.findIndex(function (r) { return r.indexOf(voisin) >= 0; });
    var j = n.rangees[i].indexOf(voisin);
    n.rangees[i].splice(apres ? j + 1 : j, 0, id);
    n.tiroir = n.tiroir.filter(function (x) { return x !== id; });
    return n;
}

// Pose « id » seul sur une ligne, avant la ligne « index » (index = longueur : à la fin).
function ligneSeule(disp, id, index) {
    var n = copie(disp);
    var avant = n.rangees.slice(0, index).map(function (r) { return r.filter(function (x) { return x !== id; }); })
                         .filter(function (r) { return r.length; }).length;
    n.rangees = sans(n.rangees, id);
    n.rangees.splice(avant, 0, [id]);
    n.tiroir = n.tiroir.filter(function (x) { return x !== id; });
    return n;
}

function retirer(disp, id) {
    if (CATALOGUE[id] && CATALOGUE[id].fixe) return null;
    var n = copie(disp);
    n.rangees = sans(n.rangees, id);
    if (n.tiroir.indexOf(id) < 0) n.tiroir.push(id);
    return n;
}

function ajouter(disp, id) {
    return ligneSeule(disp, id, disp.rangees.length);
}

// Au clavier (mode édition) : déplacer un module d'un cran.
// "g"/"d" : échange avec son voisin dans la ligne ; "h"/"b" : s'il partage sa
// ligne, il en sort (seul, juste au-dessus ou en dessous) ; s'il est seul, sa
// ligne passe avant la précédente ou après la suivante. Rend null si rien ne bouge.
function deplacer(disp, id, sens) {
    var n = copie(disp);
    var r = n.rangees.findIndex(function (x) { return x.indexOf(id) >= 0; });
    if (r < 0) return null;
    var ligne = n.rangees[r], i = ligne.indexOf(id);
    if (sens === "g" || sens === "d") {
        var j = sens === "g" ? i - 1 : i + 1;
        if (j < 0 || j >= ligne.length) return null;
        ligne[i] = ligne[j];
        ligne[j] = id;
        return n;
    }
    if (ligne.length > 1) {
        ligne.splice(i, 1);
        n.rangees.splice(sens === "h" ? r : r + 1, 0, [id]);
        return n;
    }
    var k = sens === "h" ? r - 1 : r + 1;
    if (k < 0 || k >= n.rangees.length) return null;
    n.rangees[r] = n.rangees[k];
    n.rangees[k] = [id];
    return n;
}

// Ordre de lecture des modules placés (pour la sélection au clavier)
function ordre(disp) {
    return disp.rangees.reduce(function (a, r) { return a.concat(r); }, []);
}

// Touches de l'atelier : réordonner, retirer, ajouter
function deplacerTouche(disp, de, vers) {
    var n = copie(disp);
    n.atelier.splice(vers, 0, n.atelier.splice(de, 1)[0]);
    return n;
}
function retirerTouche(disp, i) {
    var n = copie(disp);
    n.atelier.splice(i, 1);
    return n;
}
function ajouterTouche(disp, id) {
    var n = copie(disp);
    if (n.atelier.indexOf(id) < 0) n.atelier.push(id);
    return n;
}

function redimensionner(disp, id, h, l) {
    var n = copie(disp);
    n.tailles[id] = { h: Math.max(0, Math.min(2, h)), l: Math.max(1, Math.min(3, l)) };
    return n;
}

// --- Placement --------------------------------------------------------------
// Coupe une rangée en lignes visibles : un module qui ne tient pas passe à la ligne.
function couper(ids, tailles, largeur, ecart) {
    var lignes = [], cour = [], somme = 0;
    ids.forEach(function (id) {
        var m = largeurMin(id, tailles);
        if (cour.length && somme + ecart + m > largeur) {
            lignes.push(cour);
            cour = [];
            somme = 0;
        }
        somme += (cour.length ? ecart : 0) + m;
        cour.push(id);
    });
    if (cour.length) lignes.push(cour);
    return lignes;
}

// Largeurs d'une ligne : partage selon les poids, sans passer sous le minimum.
function largeurs(ids, tailles, largeur, ecart) {
    var libre = largeur - ecart * (ids.length - 1);
    var res = {}, fixes = {}, reste = libre, poidsRestant = 0;
    ids.forEach(function (id) { poidsRestant += taille(tailles, id).l; });
    var change = true;
    while (change) {
        change = false;
        ids.forEach(function (id) {
            if (fixes[id]) return;
            var part = reste * taille(tailles, id).l / poidsRestant;
            var m = Math.min(largeurMin(id, tailles), libre);
            if (part < m) {
                fixes[id] = true;
                res[id] = m;
                reste -= m;
                poidsRestant -= taille(tailles, id).l;
                change = true;
            }
        });
        if (poidsRestant <= 0) break;
    }
    ids.forEach(function (id) {
        if (!fixes[id]) res[id] = reste * taille(tailles, id).l / poidsRestant;
    });
    return res;
}

// Place les modules. hauteurs : { id: hauteur } ; un module absent de « hauteurs »
// ou de hauteur 0 est sauté (rien à montrer, comme le lecteur sans musique).
// colonnes : 1, ou 2 pour la position « large » (en-tête et recherche en haut sur
// toute la largeur, le reste réparti en deux colonnes équilibrées).
// Rend { places: {id: {x, y, w, h, rangee}}, rangees: [{index, x, y, w, h}], hauteur }.
function placer(disp, largeur, hauteurs, ecart, colonnes) {
    var places = {}, infos = [];
    var visibles = disp.rangees.map(function (r) {
        return r.filter(function (id) { return (hauteurs[id] || 0) > 0; });
    });
    function poserRangee(index, x0, y0, w) {
        var ids = visibles[index];
        var y = y0;
        if (!ids.length) {
            infos.push({ index: index, x: x0, y: y0, w: w, h: 0, vide: true });
            return y0;
        }
        var lignes = couper(ids, disp.tailles, w, ecart);
        lignes.forEach(function (ligne, k) {
            var ls = largeurs(ligne, disp.tailles, w, ecart);
            var x = x0, hMax = 0;
            ligne.forEach(function (id) {
                places[id] = { x: x, y: y, w: ls[id], h: hauteurs[id], rangee: index };
                x += ls[id] + ecart;
                hMax = Math.max(hMax, hauteurs[id]);
            });
            // Les modules d'une même ligne prennent la même hauteur de case.
            ligne.forEach(function (id) { places[id].hCase = hMax; });
            y += hMax + ecart;
        });
        infos.push({ index: index, x: x0, y: y0, w: w, h: y - ecart - y0, coupee: lignes.length > 1 });
        return y;
    }
    var y = 0;
    if (colonnes === 2 && largeur >= 700) {
        var i = 0;
        while (i < visibles.length && disp.rangees[i].some(function (id) { return id === "entete" || id === "recherche"; }))
            y = poserRangee(i++, 0, y, largeur);
        var wc = (largeur - 2 * ecart) / 2;
        var hauteurRangee = function (k) {
            return visibles[k].reduce(function (m, id) { return Math.max(m, hauteurs[id]); }, 0) + (visibles[k].length ? ecart : 0);
        };
        var total = 0;
        for (var k = i; k < visibles.length; k++) total += hauteurRangee(k);
        var acc = 0, y1 = y, y2 = y, gauche = true;
        for (k = i; k < visibles.length; k++) {
            var hk = hauteurRangee(k);
            if (gauche && acc > 0 && acc + hk / 2 > total / 2) gauche = false;
            if (gauche) { y1 = poserRangee(k, 0, y1, wc); acc += hk; }
            else y2 = poserRangee(k, wc + 2 * ecart, y2, wc);
        }
        y = Math.max(y1, y2);
    } else {
        for (var j = 0; j < visibles.length; j++)
            y = poserRangee(j, 0, y, largeur);
    }
    return { places: places, rangees: infos, hauteur: Math.max(0, y - ecart) };
}

// --- Glisser-déposer : quelle zone est sous le pointeur ? -------------------
// Rend { zone: "g:id" | "d:id" | "l:index", ok: bool, x, y, w, h } (trait à dessiner).
function cible(disp, geo, glisse, px, py, ecart) {
    var ids = Object.keys(geo.places);
    for (var n = 0; n < ids.length; n++) {
        var id = ids[n], p = geo.places[id];
        var hc = p.hCase || p.h;
        if (px < p.x || px > p.x + p.w || py < p.y - ecart / 2 || py > p.y + hc + ecart / 2) continue;
        var rang = disp.rangees[p.rangee];
        var bord = Math.min(18, hc * 0.22);
        var info = geo.rangees.filter(function (r) { return r.index === p.rangee; })[0];
        if (py < p.y + bord)
            return { zone: "l:" + p.rangee, ok: true, x: info.x, y: info.y - ecart / 2 - 2, w: info.w, h: 4 };
        if (py > p.y + hc - bord)
            return { zone: "l:" + (p.rangee + 1), ok: true, x: info.x, y: info.y + info.h + ecart / 2 - 2, w: info.w, h: 4 };
        if (id === glisse)
            return { zone: "", ok: false };
        var place = rang.indexOf(glisse) >= 0 || rang.length < MAX_PAR_LIGNE;
        if (!place)
            return { zone: "", ok: false, plein: true, x: p.x, y: p.y, w: p.w, h: hc };
        var apres = px > p.x + p.w / 2;
        return { zone: (apres ? "d:" : "g:") + id, ok: true, x: apres ? p.x + p.w - 2 : p.x - 2, y: p.y, w: 4, h: hc };
    }
    // Entre deux lignes (ou au-dessus, ou en dessous) : seul sur une nouvelle ligne.
    var meilleur = null;
    geo.rangees.forEach(function (r) {
        if (r.vide || px < r.x - ecart || px > r.x + r.w + ecart) return;
        [[r.index, r.y - ecart / 2], [r.index + 1, r.y + r.h + ecart / 2]].forEach(function (c) {
            var d = Math.abs(py - c[1]);
            if (!meilleur || d < meilleur.d) meilleur = { d: d, index: c[0], y: c[1], x: r.x, w: r.w };
        });
    });
    if (!meilleur)
        return { zone: "l:" + disp.rangees.length, ok: true, x: 0, y: geo.hauteur + ecart / 2 - 2, w: 0, h: 4 };
    return { zone: "l:" + meilleur.index, ok: true, x: meilleur.x, y: meilleur.y - 2, w: meilleur.w, h: 4 };
}

// Applique le dépôt : rend la nouvelle disposition, ou null si rien ne change.
function deposer(disp, glisse, zone) {
    if (!zone) return null;
    var t = zone.split(":");
    if (t[0] === "l") return ligneSeule(disp, glisse, parseInt(t[1]));
    var voisin = zone.slice(2);
    return aCote(disp, glisse, voisin, t[0] === "d");
}

// Pour enregistrer : seulement ce qui compte, dans un ordre lisible.
function pourFichier(disp) {
    return { rangees: disp.rangees, tiroir: disp.tiroir, tailles: disp.tailles, atelier: disp.atelier, position: disp.position };
}
