// Géré par Foyer. Élément des réglages (Carte).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Rectangle {
    default property alias contenu: colonne.data
    implicitHeight: colonne.implicitHeight + 28
    radius: 18
    color: Theme.voile(0.045)
    ColumnLayout {
        id: colonne
        x: 14
        y: 14
        width: parent.width - 28
        spacing: 10
    }
}
