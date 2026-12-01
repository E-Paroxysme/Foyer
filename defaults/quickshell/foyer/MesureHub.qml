// Géré par Foyer. Chronométrage du hub pour « foyer mesure » (bin/foyer-mesure) :
// ouverture, recherche, première ouverture de Réglages et Applications. Pour
// chaque étape : délai jusqu'à la première image, nombre d'images et images
// perdues (une image qui met plus d'1,6 fois la durée normale à venir). Le
// résultat est écrit dans $XDG_RUNTIME_DIR/foyer-mesure.json.
//   qs -c foyer ipc call mesure hub
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: mesure
    property var hub: null
    property bool enCours: false
    property var etapes: []
    property var resultats: []
    property int index: 0
    // Étape en cours
    property string nom: ""
    property double debut: 0
    property double premiere: -1
    property var durees: []
    property double creation: -1

    FrameAnimation {
        id: images
        running: false
        onTriggered: {
            if (mesure.premiere < 0)
                mesure.premiere = Date.now() - mesure.debut;
            else
                mesure.durees.push(frameTime * 1000);
        }
    }

    FileView {
        id: sortie
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/foyer-mesure.json"
        printErrors: false
    }

    Timer {
        id: suite
        onTriggered: mesure.finEtape()
    }

    function lancer() {
        if (enCours || !hub)
            return;
        enCours = true;
        resultats = [];
        index = 0;
        // [nom, action (avant la mesure), durée de la mesure en ms]
        etapes = [
            [Langue.t("fermer"), () => hub.ouvert = false, 400, false],
            ["ouverture", () => hub.ouvert = true, 700, true],
            ["recherche", () => hub.taperRecherche("fi"), 600, true],
            ["effacer", () => hub.taperRecherche(""), 500, true],
            ["reglages", () => hub.vue = "reglages", 700, true],
            ["retour", () => hub.vue = "accueil", 500, true],
            ["reglages2", () => hub.vue = "reglages", 600, true],
            ["applications", () => hub.vue = "applications", 700, true],
            ["fin", () => { hub.vue = "accueil"; hub.ouvert = false; }, 300, false]
        ];
        etape();
    }

    function etape() {
        const e = etapes[index];
        nom = e[0];
        durees = [];
        premiere = -1;
        debut = Date.now();
        images.running = e[3];
        e[1]();
        // Les vues sont créées de façon synchrone à leur première ouverture :
        // le temps passé dans l'action est le temps de création.
        creation = Date.now() - debut;
        suite.interval = e[2];
        suite.restart();
    }

    function finEtape() {
        images.running = false;
        const e = etapes[index];
        if (e[3]) {
            const tri = durees.slice().sort((a, b) => a - b);
            const normale = tri.length ? tri[Math.floor(tri.length / 2)] : 16.7;
            const seuil = Math.max(normale * 1.6, 20);
            resultats.push({
                etape: nom,
                action: Math.round(creation),
                premiereImage: Math.round(premiere),
                images: durees.length,
                perdues: durees.filter(d => d > seuil).length,
                pire: Math.round(tri.length ? tri[tri.length - 1] : 0),
                normale: Math.round(normale * 10) / 10
            });
        }
        index++;
        if (index < etapes.length) {
            etape();
            return;
        }
        enCours = false;
        sortie.setText(JSON.stringify({ quand: new Date().toISOString(), etapes: resultats }) + "\n");
    }
}
