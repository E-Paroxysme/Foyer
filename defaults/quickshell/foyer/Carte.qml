// Géré par Foyer. Élément des réglages (Carte).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Rectangle {
    default property alias contenu: colonne.data
    implicitHeight: colonne.implicitHeight + 28
    radius: Theme.retro ? 14 : 18
    color: Theme.plaque(0.045)
    border.width: Theme.retro ? 1 : 0
    border.color: Theme.moduleBord
    ColumnLayout {
        id: colonne
        x: 14
        y: 14
        width: parent.width - 28
        spacing: 10
    }
}
