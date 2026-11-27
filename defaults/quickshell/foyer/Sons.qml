// Géré par Foyer. Sons système discrets (clic des touches, ouverture du hub,
// notification). Désactivables dans Réglages › Son (« sons.actifs » de
// ~/.config/foyer/reglages.json). Fichiers : ~/.local/share/foyer/defaults/sons.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: sons
    property bool actifs: false
    property real volume: 0.5
    property double dernier: 0
    readonly property string dossier: Quickshell.env("HOME") + "/.local/share/foyer/defaults/sons"

    FileView {
        path: Quickshell.env("HOME") + "/.config/foyer/reglages.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const r = JSON.parse(text());
                sons.actifs = !!(r.sons && r.sons.actifs);
                sons.volume = r.sons && r.sons.volume !== undefined ? r.sons.volume : 0.5;
            } catch (e) {
                sons.actifs = false;
            }
        }
    }

    // Pour essayer depuis les Réglages, même avant que le fichier soit relu.
    function essayer(nom) {
        Quickshell.execDetached(["pw-play", "--volume", String(volume), dossier + "/" + nom + ".wav"]);
    }

    // nom : touche, ouverture, notification, capture, alerte
    function jouer(nom) {
        if (!actifs)
            return;
        const t = Date.now();
        if (nom === "touche" && t - dernier < 60)
            return;
        dernier = t;
        Quickshell.execDetached(["pw-play", "--volume", String(volume), dossier + "/" + nom + ".wav"]);
    }
}
