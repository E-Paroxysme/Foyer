// Géré par Foyer. Élément des réglages (LigneInter).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

RowLayout {
    id: li
    property string titre
    property string aide
    property bool actif
    signal bascule(bool valeur)
    Layout.fillWidth: true
    spacing: 12
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        Text { text: li.titre; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
        Text { visible: li.aide !== ""; Layout.fillWidth: true; text: li.aide; color: Theme.discret; font.family: Theme.police; font.pixelSize: 12; wrapMode: Text.Wrap }
    }
    Interrupteur { actif: li.actif; onBascule: v => li.bascule(v) }
}
