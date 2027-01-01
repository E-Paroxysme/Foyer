// Géré par Foyer. Interrupteur aux couleurs du thème. En Atelier : une glissière,
// comme sur une vieille chaîne ; le creux s'allume du côté découvert.
import QtQuick

Rectangle {
    id: inter
    property bool actif: false
    signal bascule(bool valeur)
    implicitWidth: Theme.retro ? 52 : 44
    implicitHeight: Theme.retro ? 26 : 24
    radius: Theme.retro ? 7 : 12
    color: actif ? Theme.accent : (Theme.retro ? Theme.creux : Theme.voile(0.18))
    border.width: Theme.retro ? 1 : 0
    border.color: actif ? Theme.accentFonce : Theme.toucheBord
    Behavior on color {
        ColorAnimation { duration: 160 }
    }
    // Atelier : ombre du bord du creux
    Rectangle { visible: Theme.retro; x: 1; y: 1; width: parent.width - 2; height: 3; radius: 2; color: inter.actif ? Theme.accentFonce : Theme.toucheBord; opacity: 0.55 }
    Rectangle {
        id: bouton
        y: Theme.retro ? 2 : 3
        x: inter.actif ? inter.width - width - y : y
        width: Theme.retro ? 27 : 18
        height: Theme.retro ? 22 : 18
        radius: Theme.retro ? 5 : 9
        color: Theme.retro ? Theme.toucheBas : Theme.texte
        gradient: Theme.retro ? relief : null
        border.width: Theme.retro ? 1 : 0
        border.color: Theme.toucheBord
        Gradient {
            id: relief
            GradientStop { position: 0; color: Theme.toucheHaut }
            GradientStop { position: 1; color: Theme.toucheBas }
        }
        // Stries sous le doigt
        Row {
            visible: Theme.retro
            anchors.centerIn: parent
            spacing: 3
            Repeater { model: 3; delegate: Rectangle { width: 2; height: 10; radius: 1; color: Theme.toucheOmbre } }
        }
        Behavior on x {
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (Theme.retro)
                Sons.jouer("touche");
            inter.bascule(!inter.actif);
        }
    }
}
