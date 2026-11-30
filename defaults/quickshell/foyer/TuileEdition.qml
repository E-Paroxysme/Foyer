// Géré par Foyer. Par-dessus une touche épinglée, en mode édition du racine : on la
// glisse sur une autre pour changer l'ordre ; ✕ la désépingle.
import QtQuick

Item {
    id: e
    required property var racine
    required property int index
    required property Item grille         // la grille des touches (pour trouver la cible)
    property string genre: "tuile"        // « tuile » (touches épinglées) ou « atelier »
    readonly property bool tenue: racine.tuileGlissee === index && racine.genreGlisse === genre
    visible: racine.edition
    z: 10

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: 14
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: e.racine.genreGlisse === e.genre && e.racine.tuileCible === e.index && !e.tenue
    }
    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: {
            e.racine.genreGlisse = e.genre;
            e.racine.tuileGlissee = e.index;
            e.racine.tuileCible = -1;
        }
        onPositionChanged: mouse => {
            if (!pressed)
                return;
            const p = mapToItem(e.grille, mouse.x, mouse.y);
            e.racine.tuileCible = e.racine.tuileSous(e.grille, p.x, p.y);
        }
        onReleased: e.racine.deposerTuile()
        onCanceled: {
            e.racine.tuileGlissee = -1;
            e.racine.tuileCible = -1;
        }
    }
    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: -6
        width: 20
        height: 20
        radius: 10
        color: zoneX.containsMouse ? Theme.zoneRouge : Theme.toucheSombre
        Text {
            anchors.centerIn: parent
            text: "✕"
            color: "#f2f0ea"
            font.pixelSize: 10
            font.weight: Font.Bold
        }
        MouseArea {
            id: zoneX
            anchors.fill: parent
            anchors.margins: -8         // ~36 px : les touches sont serrées
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: e.genre === "atelier" ? e.racine.retirerTouche(e.index) : e.racine.desepingler(e.index)
        }
    }
}
