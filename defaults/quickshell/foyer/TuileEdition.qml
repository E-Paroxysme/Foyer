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
    // ✕ de la touche : DANS la touche, et plus petit que celui du module (22 px),
    // pour qu'on ne les confonde pas et qu'un clic ne range pas tout le module
    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        // Touches jusqu'à 50 px (épinglées, icône seule) : ✕ plus petit, collé au coin, pour ne
        // pas couvrir l'icône
        readonly property bool petit: e.height < 50     // touches épinglées : 48 px
        anchors.margins: petit ? 2 : 4
        width: petit ? 14 : 18
        height: width
        radius: width / 2
        color: zoneX.containsMouse ? Theme.alerte : Theme.toucheSombre
        Text {
            anchors.centerIn: parent
            text: "✕"
            color: Theme.surSombre
            font.pixelSize: parent.petit ? 8 : 10
            font.weight: Font.Bold
        }
        MouseArea {
            id: zoneX
            anchors.fill: parent
            anchors.margins: -5         // ~28 px, sans déborder sur la touche voisine
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: e.genre === "atelier" ? e.racine.retirerTouche(e.index) : e.racine.desepingler(e.index)
        }
    }
}
