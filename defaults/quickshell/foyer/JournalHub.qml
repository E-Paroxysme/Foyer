// Géré par Foyer. Journal des erreurs de l'interface : les commandes qui
// échouent (Commande.qml) y sont notées, en mémoire et dans
// ~/.local/state/foyer/hub-erreurs.json (les 100 dernières), que
// « foyer verifier » résume (« météo : échoue depuis 2 h »).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: journal
    property var entrees: []                 // [{ quand, nom, message }], la plus récente à la fin
    // Dernière erreur par source (pour afficher « indisponible » dans un module)
    property var parSource: ({})

    function noter(nom, message) {
        const e = { quand: new Date().toISOString(), nom: nom, message: message };
        const l = entrees.concat([e]);
        entrees = l.length > 100 ? l.slice(l.length - 100) : l;
        const p = Object.assign({}, parSource);
        p[nom] = e;
        parSource = p;
        console.warn("Foyer : " + nom + " : " + message);
        ecriture.restart();
    }

    // Écriture regroupée : au plus une toutes les 2 s
    Timer {
        id: ecriture
        interval: 2000
        onTriggered: fichier.setText(JSON.stringify(journal.entrees, null, 1) + "\n")
    }
    FileView {
        id: fichier
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/foyer/hub-erreurs.json"
        printErrors: false
    }
}
