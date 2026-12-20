// Géré par Foyer. Données des nouveaux chapitres (bin/foyer-chapitres), partagées
// par la carte du bureau (BureauChapitres) et le module du hub (ModChapitres) :
// réglages (~/.config/foyer/chapitres.json) et sorties, lus, historique
// (~/.local/share/foyer/chapitres.json), relus dès qu'ils changent.
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: donnees
    readonly property string outil: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-chapitres"
    property var reglages: ({ actif: false, carte: true, notifier: true, position: "bas-droite", series: [] })
    property var sorties: []
    property var historique: []
    property string erreur: ""
    readonly property int nouveaux: sorties.filter(s => !s.lu).length
    // Non lus d'abord (du plus récent au plus ancien), puis les lus
    readonly property var triees: sorties.filter(s => !s.lu).concat(sorties.filter(s => s.lu))

    function action(args) {
        Quickshell.execDetached([outil].concat(args));
    }
    function lire(id) {
        action(["lire", id]);
    }

    property FileView fichierReglages: FileView {
        path: Quickshell.env("HOME") + "/.config/foyer/chapitres.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                donnees.reglages = Object.assign({ actif: false, carte: true, notifier: true, position: "bas-droite", series: [] }, JSON.parse(text()));
            } catch (e) {}
        }
    }
    property FileView fichierDonnees: FileView {
        path: Quickshell.env("HOME") + "/.local/share/foyer/chapitres.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text());
                donnees.sorties = d.sorties || [];
                donnees.historique = d.historique || [];
                donnees.erreur = d.erreur || "";
            } catch (e) {}
        }
    }
}
