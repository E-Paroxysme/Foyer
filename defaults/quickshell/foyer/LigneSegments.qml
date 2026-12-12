// Géré par Foyer. Élément des réglages (LigneSegments).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

RowLayout {
    id: ls
    property string titre
    property string aide: ""
    property var choix: []
    property var valeur
    signal choisi(var valeur)
    Layout.fillWidth: true
    spacing: 12
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        Text { Layout.fillWidth: true; text: ls.titre; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; wrapMode: Text.Wrap }
        Text { visible: ls.aide !== ""; Layout.fillWidth: true; text: ls.aide; color: Theme.discret; font.family: Theme.police; font.pixelSize: 12; wrapMode: Text.Wrap }
    }
    Segments { choix: ls.choix; valeur: ls.valeur; onChoisi: v => ls.choisi(v) }
}
