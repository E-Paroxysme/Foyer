// Géré par Foyer. Module notes du hub : un pense-bête, enregistré tout seul dans
// ~/.config/foyer/notes.txt (une seconde après la dernière frappe).
// Petit : quelques lignes ; normal : une page ; grand : une grande page.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

CadreModule {
    id: mod
    property int cran: 1
    property bool charge: false
    signal finEdition                      // Échap : rend le clavier à la recherche

    titre: Langue.t("NOTES")
    detail: zone.activeFocus ? Langue.t("ENTRÉE : NOUVELLE LIGNE") : ""
    marge: cran === 0 ? 10 : 14
    teinte: Theme.retro ? "#fff6d6" : Theme.carte

    FileView {
        id: fichier
        path: Quickshell.env("HOME") + "/.config/foyer/notes.txt"
        printErrors: false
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
        Layout.preferredHeight: [62, 120, 220][mod.cran]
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
