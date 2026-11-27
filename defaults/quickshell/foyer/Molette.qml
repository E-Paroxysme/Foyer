// Géré par Foyer. Molette graduée (thème Atelier), pour le volume.
// Glisser vers le haut ou le bas, ou la molette de la souris, pour régler.
//   Molette { valeur: 64; onChanger: v => ... }
import QtQuick

Item {
    id: molette
    property real valeur: 50              // 0 à 100
    property bool coupee: false
    property real taille: 120
    signal changer(real v)

    implicitWidth: taille
    implicitHeight: taille
    readonly property real angle: -135 + Math.max(0, Math.min(100, coupee ? 0 : valeur)) * 2.7

    Repeater {
        model: 21
        delegate: Rectangle {
            id: cran
            required property int index
            readonly property bool long: index % 5 === 0
            x: molette.taille / 2 - width / 2
            y: 2
            width: long ? 2.2 : 1.4
            height: long ? 9 : 6
            radius: 1
            color: !molette.coupee && index * 5 <= molette.valeur ? Theme.accent : Theme.ledEteinte
            transform: Rotation {
                origin.x: cran.width / 2
                origin.y: molette.taille / 2 - 2
                angle: -135 + cran.index * 13.5
            }
        }
    }

    Rectangle {
        id: bouton
        anchors.centerIn: parent
        width: molette.taille * 0.68
        height: width
        radius: width / 2
        border.width: 1
        border.color: Theme.toucheBord
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.toucheHaut }
            GradientStop { position: 1; color: Qt.darker(Theme.toucheBas, 1.08) }
        }
        rotation: molette.angle
        Behavior on rotation {
            enabled: Theme.animations
            NumberAnimation { duration: 90 }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.08
            width: 4
            height: parent.height * 0.2
            radius: 2
            color: Theme.accent
        }
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.56
            height: width
            radius: width / 2
            color: Theme.toucheHaut
            border.width: 1
            border.color: Qt.rgba(0, 0, 0, 0.06)
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.SizeVerCursor
        property real depart: 0
        property real valeurDepart: 0
        onPressed: mouse => {
            depart = mouse.y;
            valeurDepart = molette.valeur;
        }
        onPositionChanged: mouse => {
            if (pressed)
                molette.changer(Math.max(0, Math.min(100, valeurDepart + (depart - mouse.y) * 0.6)));
        }
        onWheel: wheel => molette.changer(Math.max(0, Math.min(100, molette.valeur + (wheel.angleDelta.y > 0 ? 3 : -3))))
    }
}
