// Géré par Foyer. État du bureau, partagé par toute l'interface : quels bibelots
// sont posés et où (~/.config/foyer/bibelots.json), ceux que chacun a créés
// (bin/foyer-bibelots), la grille de l'écran, et ce qui est ouvert.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Bibelots.js" as B

Singleton {
    id: bureau
    property bool ranger: false                 // mode « Ranger le bureau »
    property bool panneauChapitres: false       // tableau des séries
    signal ouvrirVue(string nom)                // une vue du hub (calendrier…)

    // Écran du portable en priorité : un vidéoprojecteur en écran étendu ne
    // montre pas les rendez-vous.
    readonly property var ecran: {
        const l = Array.from(Quickshell.screens || []);
        return l.find(s => /^(eDP|LVDS|DSI)/.test(String(s.name))) || l[0] || null;
    }
    readonly property var grille: B.grille(ecran ? ecran.width : 1920, ecran ? ecran.height : 1080)

    // --- Catalogue : ceux de Foyer, puis les bibelots perso ---------------------
    property var perso: []
    readonly property var definitions: {
        const d = Object.assign({}, B.CATALOGUE);
        for (const b of perso)
            d[b.id] = B.definition(b);
        return d;
    }
    readonly property var tous: B.ORDRE.concat(perso.map(b => b.id))
    function nom(id) {
        const d = definitions[id];
        return d ? (d.perso ? d.nom : Langue.t(d.nom)) : id;
    }
    FileView {
        path: Quickshell.env("HOME") + "/.local/state/foyer/bibelots.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                bureau.perso = JSON.parse(text()).bibelots || [];
            } catch (e) {}
        }
        onLoadFailed: bureau.perso = []
    }
    // Fichier QML ajouté après coup (bibelot perso, élément d'ambiance) : par une
    // adresse relative à la configuration. Avec « file:// », Quickshell ne lui
    // donnerait pas les singletons (Theme, Langue…).
    function adresse(chemin) {
        const i = String(chemin).indexOf("/quickshell/foyer/");
        return i >= 0 ? Qt.resolvedUrl(String(chemin).slice(i + 18)) : "file://" + chemin;
    }
    readonly property string outil: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-bibelots"
    function recharger() {
        Quickshell.execDetached([outil, "recharger"]);
    }

    // --- Rangement ----------------------------------------------------------------
    property var brut: null                     // le fichier tel quel ; null : jamais rangé
    readonly property var places: brut ? B.adapter(brut.places, brut.grille, grille, definitions) : depart
    // Jamais rangé : la carte des chapitres reste dans le coin choisi avant
    readonly property var depart: {
        const r = chapitres.reglages;
        if (!r.actif || r.carte === false)
            return [];
        const c = String(r.position || "bas-droite"), t = B.CATALOGUE.chapitres.taille;
        const p = B.proche([], "chapitres", c.indexOf("gauche") > 0 ? 0 : grille.col, c.indexOf("haut") === 0 ? 0 : grille.lig, t[0], t[1], grille);
        return p ? [p] : [];
    }
    FileView {
        id: fichier
        path: Quickshell.env("HOME") + "/.config/foyer/bibelots.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text());
                bureau.brut = { grille: d.grille || null, places: d.places || [] };
            } catch (e) {}
        }
    }
    function enregistrer(liste) {
        const d = { grille: [grille.col, grille.lig], places: liste };
        brut = d;
        fichier.setText(JSON.stringify(d, null, 1) + "\n");
        if (liste.some(p => p.id === "chapitres") && !chapitres.reglages.actif)
            chapitres.action(["activer", "oui"]);
    }

    readonly property ChapitresDonnees chapitres: ChapitresDonnees {}
}
