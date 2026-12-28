// Géré par Foyer. Petit afficheur : écran ambre en Atelier, grands caractères
// ailleurs. Une ligne principale, une ligne secondaire.
//   Afficheur { grand: "20:30"; petit: "Réunion" }
import QtQuick

Rectangle {
    id: aff
    property string grand: ""
    property string petit: ""
    property real tailleGrand: 36
    signal clic
    property bool cliquable: false
    implicitHeight: col.implicitHeight + (Theme.retro ? 16 : 0)
    radius: 8
    color: Theme.retro ? Theme.afficheur : "transparent"
    border.width: Theme.retro ? 2 : 0
    border.color: Theme.moduleBord
    Column {
        id: col
        x: Theme.retro ? 12 : 0
        width: parent.width - 2 * x
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.retro ? -2 : 1
        Text {
            visible: text !== ""
            width: parent.width
            elide: Text.ElideRight
            text: Theme.retro ? aff.grand.toUpperCase() : aff.grand
            color: Theme.retro ? Theme.encreAfficheur : Theme.texte
            font.family: Theme.retro ? Theme.policeAfficheur : Theme.police
            font.pixelSize: aff.tailleGrand
            font.weight: Theme.retro ? Font.Normal : Font.DemiBold
        }
        Text {
            visible: text !== ""
            width: parent.width
            elide: Text.ElideRight
            text: Theme.retro ? aff.petit.toUpperCase() : aff.petit
            color: Theme.retro ? Theme.encreAfficheur : Theme.texte
            opacity: Theme.retro ? 0.8 : 1
            font.family: Theme.retro ? Theme.policeAfficheur : Theme.police
            font.pixelSize: Theme.retro ? 20 : 15
        }
    }
    MouseArea {
        anchors.fill: parent
        enabled: aff.cliquable
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: aff.clic()
    }
}
