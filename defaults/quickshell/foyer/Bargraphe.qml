// Géré par Foyer. Bargraphe à LED (thème Atelier) : niveaux de remplissage
// (disque, mémoire). Vert, puis jaune, puis rouge vers la fin.
//   Bargraphe { valeur: 0.71; segments: 24; vertical: false }
import QtQuick

Item {
    id: barre
    property real valeur: 0               // 0 à 1
    property int segments: 24
    property bool vertical: false
    property bool sombre: true            // LED sur fond noir (sinon segments d'encre)
    property real seuilJaune: 0.75
    property real seuilRouge: 0.88
    readonly property int allumes: Math.round(Math.max(0, Math.min(1, valeur)) * segments)

    implicitWidth: vertical ? 14 : 200
    implicitHeight: vertical ? 120 : 14

    Grid {
        anchors.fill: parent
        columns: barre.vertical ? 1 : barre.segments
        rows: barre.vertical ? barre.segments : 1
        spacing: 2
        layoutDirection: Qt.LeftToRight
        flow: Grid.LeftToRight
        Repeater {
            model: barre.segments
            delegate: Rectangle {
                required property int index
                readonly property int rang: barre.vertical ? barre.segments - 1 - index : index
                readonly property real part: (rang + 1) / barre.segments
                readonly property bool allume: rang < barre.allumes
                readonly property color teinte: !barre.sombre ? (part > barre.seuilRouge ? Theme.alerte : Theme.encre)
                    : (part > barre.seuilRouge ? Theme.alerte : (part > barre.seuilJaune ? Theme.ledJaune : Theme.ledVerte))
                width: barre.vertical ? barre.width : (barre.width - (barre.segments - 1) * 2) / barre.segments
                height: barre.vertical ? (barre.height - (barre.segments - 1) * 2) / barre.segments : barre.height
                radius: 1.5
                color: allume ? teinte : (barre.sombre ? Theme.ledEteinteSombre : Theme.ledEteinte)
            }
        }
    }
}
