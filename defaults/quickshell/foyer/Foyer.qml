// Géré par Foyer. Chemins communs de l'interface.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property string dossier: Quickshell.env("HOME") + "/.local/share/foyer"
    // Lancer une application (bin/foyer-lancer : uwsm-app, sinon uwsm app)
    readonly property string lanceur: dossier + "/bin/foyer-lancer"
}
