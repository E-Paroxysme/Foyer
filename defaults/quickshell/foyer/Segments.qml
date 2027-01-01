// Géré par Foyer. Choix exclusif en pilules (ex. 5 min · 10 min · Jamais). En
// Atelier : un clavier de touches liées, la choisie reste enfoncée, voyant allumé.
import QtQuick

Rectangle {
    id: seg
    property var choix: []          // [{ nom, valeur }]
    property var valeur
    signal choisi(var valeur)
    implicitWidth: rang.implicitWidth + (Theme.retro ? 6 : 8)
    implicitHeight: 36
    radius: Theme.retro ? 9 : 18
    color: Theme.retro ? Theme.creux : Qt.rgba(0, 0, 0, 0.22)
    border.width: Theme.retro ? 1 : 0
    border.color: Theme.toucheBord
    Row {
        id: rang
        anchors.centerIn: parent
        spacing: Theme.retro ? 2 : 4
        Repeater {
            model: seg.choix
            delegate: Rectangle {
                required property var modelData
                readonly property bool pris: String(modelData.valeur) === String(seg.valeur)
                width: libelle.implicitWidth + (Theme.retro ? 24 : 26)
                height: Theme.retro ? 30 : 28
                radius: Theme.retro ? 7 : 14
                color: Theme.retro ? (pris ? Theme.toucheSombre : Theme.toucheBas) : (pris ? Theme.accent : (zone.containsMouse ? Theme.voile(0.06) : "transparent"))
                gradient: Theme.retro && !pris ? relief : null
                border.width: Theme.retro ? 1 : 0
                border.color: pris ? Theme.toucheSombreBord : Theme.toucheBord
                Gradient {
                    id: relief
                    GradientStop { position: 0; color: Theme.toucheHaut }
                    GradientStop { position: 1; color: Theme.toucheBas }
                }
                Rectangle { visible: Theme.retro; anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 3 }
                    width: 12; height: 3; radius: 1.5; color: parent.pris ? Theme.accent : Theme.ledEteinte }
                Text {
                    id: libelle
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: Theme.retro ? 2 : 0
                    text: parent.modelData.nom
                    color: parent.pris ? (Theme.retro ? Theme.surSombre : Theme.surAccent) : Theme.texte
                    font.family: Theme.police
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
                MouseArea {
                    id: zone
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: seg.choisi(parent.modelData.valeur)
                }
            }
        }
    }
}
