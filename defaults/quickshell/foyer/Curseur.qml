// Géré par Foyer. Curseur (slider) fin aux couleurs du thème. En Atelier : un
// potentiomètre à glissière, avec sa fente noire et ses graduations.
import QtQuick

Item {
    id: curseur
    property real de: 0
    property real a: 100
    property real valeur: 50
    property real pas: 1
    signal deplace(real valeur)      // pendant le glissement
    signal lache(real valeur)        // au relâchement
    implicitWidth: 200
    property bool graduations: true      // Atelier : traits sous la fente
    implicitHeight: Theme.retro ? (graduations ? 34 : 24) : 22
    readonly property real ratio: Math.max(0, Math.min(1, (valeur - de) / (a - de)))
    // Graduations
    Repeater {
        model: Theme.retro && curseur.graduations ? 11 : 0
        delegate: Rectangle {
            required property int index
            x: 9 + index * (curseur.width - 19) / 10
            y: curseur.height - height
            width: 1
            height: index % 5 === 0 ? 6 : 4
            color: Theme.etiquette
            opacity: index % 5 === 0 ? 0.8 : 0.45
        }
    }
    Rectangle {
        id: fente
        y: Theme.retro && curseur.graduations ? 10 : (parent.height - height) / 2
        width: parent.width
        height: Theme.retro ? 6 : 4
        radius: height / 2
        color: Theme.retro ? Theme.toucheSombre : Qt.rgba(Theme.texte.r, Theme.texte.g, Theme.texte.b, 0.16)
        Rectangle {
            x: Theme.retro ? 2 : 0
            y: Theme.retro ? 2 : 0
            width: Math.max(0, (parent.width - 2 * x) * curseur.ratio)
            height: parent.height - 2 * y
            radius: 2
            color: Theme.accent
        }
    }
    Rectangle {
        y: fente.y + (fente.height - height) / 2
        x: (parent.width - width) * curseur.ratio
        width: Theme.retro ? 19 : 18
        height: Theme.retro ? (curseur.graduations ? 26 : 20) : 18
        radius: Theme.retro ? 4 : 9
        color: Theme.retro ? Theme.toucheBas : Theme.texte
        gradient: Theme.retro ? relief : null
        border.width: Theme.retro ? 1 : 0
        border.color: Theme.toucheBord
        Gradient {
            id: relief
            GradientStop { position: 0; color: Theme.toucheHaut }
            GradientStop { position: 1; color: Theme.toucheBas }
        }
        Rectangle { visible: Theme.retro; z: -1; anchors.fill: parent; anchors.topMargin: 2; anchors.bottomMargin: -2; radius: 4; color: Theme.toucheOmbre }
        Rectangle { visible: Theme.retro; anchors.centerIn: parent; width: 3; height: parent.height - 10; radius: 1.5; color: Theme.accent }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function calcul(mx) {
            const r = Math.max(0, Math.min(1, mx / width));
            return Math.round((curseur.de + r * (curseur.a - curseur.de)) / curseur.pas) * curseur.pas;
        }
        onPressed: m => curseur.deplace(calcul(m.x))
        onPositionChanged: m => { if (pressed) curseur.deplace(calcul(m.x)); }
        onReleased: m => curseur.lache(calcul(m.x))
    }
}
