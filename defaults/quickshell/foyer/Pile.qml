// Géré par Foyer. Une pile qui se vide segment par segment (Atelier), ou une
// rangée de braises (autres thèmes). Pile { valeur: 0.82 }
import QtQuick

Item {
    id: pile
    property real valeur: 0                 // 0 à 1
    property bool enCharge: false
    readonly property int segments: Math.max(6, Math.min(16, Math.round(width / (Theme.retro ? 22 : 19))))
    readonly property int allumes: valeur <= 0 ? 0 : Math.max(1, Math.round(Math.min(1, valeur) * segments))
    readonly property color teinte: valeur <= 0.2 && !enCharge ? Theme.alerte : (!Theme.retro ? Theme.accent : (valeur <= 0.5 ? Theme.ledJaune : Theme.ledVerte))
    implicitHeight: Theme.retro ? 34 : 6

    Rectangle {
        visible: Theme.retro
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: 10
        height: parent.height * 0.44
        radius: 3
        color: Theme.toucheOmbre
    }
    Rectangle {
        id: corps
        width: parent.width - (Theme.retro ? 7 : 0)
        height: parent.height
        radius: 7
        color: Theme.retro ? Theme.toucheSombre : "transparent"
        Row {
            anchors.fill: parent
            anchors.margins: Theme.retro ? 6 : 0
            spacing: Theme.retro ? 3 : 4
            Repeater {
                model: pile.segments
                delegate: Rectangle {
                    required property int index
                    width: (parent.width - (pile.segments - 1) * parent.spacing) / pile.segments
                    height: parent.height
                    radius: Theme.retro ? 2 : height / 2
                    color: index < pile.allumes ? pile.teinte : (Theme.retro ? Theme.ledEteinteSombre : Theme.voile(0.12))
                }
            }
        }
    }
}
