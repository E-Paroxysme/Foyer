// Géré par Foyer. Module notes du hub : un pense-bête, enregistré tout seul dans
// ~/.config/foyer/notes.txt (une seconde après la dernière frappe).
// Petit : quelques lignes ; normal : une page ; grand : une grande page.
// Vide et sans le curseur : une seule ligne (la taille choisie revient dès
// qu'on clique dedans ou qu'il y a du texte), pour ne pas allonger le hub.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

CadreModule {
    id: mod
    property int cran: 1
    property bool charge: false
    readonly property bool replie: charge && zone.text.trim() === "" && !zone.activeFocus
    signal finEdition                      // Échap : rend le clavier à la recherche

    titre: Langue.t("NOTES")
    detail: zone.activeFocus ? Langue.t("ENTRÉE : NOUVELLE LIGNE") : ""
    marge: cran === 0 ? 10 : 14
    teinte: Theme.retro ? Theme.papier : Theme.carte

    FileView {
        id: fichier
        path: Quickshell.env("HOME") + "/.config/foyer/notes.txt"
        watchChanges: true                  // le bibelot « Carnet » écrit au même endroit
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            if (!zone.activeFocus)
                zone.text = text();
            mod.charge = true;
        }
        onLoadFailed: mod.charge = true
    }
    Timer {
        id: delai
        interval: 1000
        onTriggered: fichier.setText(zone.text)
    }

    ScrollView {
        Layout.fillWidth: true
        Layout.preferredHeight: mod.replie ? 22 : [62, 120, 220][mod.cran]
        Behavior on Layout.preferredHeight {
            NumberAnimation { duration: Theme.duree * 0.6; easing.type: Easing.OutCubic }
        }
        clip: true
        TextArea {
            id: zone
            placeholderText: Langue.t("Une idée, une liste, un numéro…")
            placeholderTextColor: mod.pale
            color: mod.encre
            font.family: Theme.policeDonnees
            font.pixelSize: 13
            wrapMode: TextArea.Wrap
            selectByMouse: true
            background: null
            padding: 0
            onTextChanged: if (mod.charge && activeFocus) delai.restart()
            Keys.onEscapePressed: {
                delai.stop();
                fichier.setText(text);
                mod.finEdition();
            }
            onActiveFocusChanged: if (!activeFocus && delai.running) {
                delai.stop();
                fichier.setText(text);
            }
        }
    }
}
