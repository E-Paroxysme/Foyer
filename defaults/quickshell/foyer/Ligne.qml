// Géré par Foyer. Élément des réglages (Ligne).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

RowLayout {
    id: ligne
    property string titre
    property string valeur
    property string bouton
    signal action
    Layout.fillWidth: true
    implicitHeight: 34
    spacing: 12
    Text { text: ligne.titre; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
    Text {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignRight
        text: ligne.valeur
        color: Theme.discret
        font.family: Theme.police
        font.pixelSize: 13
        elide: Text.ElideRight
    }
    Bouton {
        visible: ligne.bouton !== ""
        texte: ligne.bouton
        onClic: ligne.action()
    }
}
