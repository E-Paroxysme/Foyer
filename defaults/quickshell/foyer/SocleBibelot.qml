// Géré par Foyer. Le socle d'un bibelot : la coque, l'étiquette, le voyant, selon
// le thème (appareil en Atelier, carte sombre ailleurs). Ce qu'on met dedans se
// place dans la zone utile.
//   SocleBibelot { titre: "Piles"; allume: true; detail: "82 %"; Text { … } }
import QtQuick

Item {
    id: socle
    property string titre: ""
    property string detail: ""              // à droite du titre
    property bool voyant: true              // le voyant (Atelier)
    property bool allume: false
    property bool alerte: false             // détail en rouge
    property real marge: 16
    default property alias contenu: zone.data
    readonly property bool avecTitre: titre !== ""

    // Épaisseur de l'appareil
    Rectangle {
        visible: Theme.retro
        anchors.fill: parent
        anchors.topMargin: 12
        radius: 18
        color: Theme.toucheOmbre
    }
    Rectangle {
        width: parent.width
        height: parent.height - (Theme.retro ? 6 : 0)
        radius: Theme.retro ? 18 : Theme.arrondiCarte
        color: Theme.retro ? Theme.coque : Theme.panneau
        border.width: 1
        border.color: Theme.retro ? Theme.toucheBord : Theme.trait
    }
    Item {
        id: tete
        visible: socle.avecTitre
        x: socle.marge + 2
        y: 13
        width: parent.width - 2 * x
        height: 16
        Rectangle {
            id: led
            visible: Theme.retro && socle.voyant
            width: 9; height: 9; radius: 5
            anchors.verticalCenter: parent.verticalCenter
            color: socle.allume ? Theme.accent : Theme.ledEteinte
            Rectangle {
                visible: socle.allume
                anchors.centerIn: parent
                width: 15; height: 15; radius: 8
                color: Theme.accent
                opacity: 0.22
            }
        }
        Text {
            anchors { left: led.visible ? led.right : parent.left; leftMargin: led.visible ? 9 : 0; right: texteDetail.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            text: Theme.retro ? socle.titre.toUpperCase() : socle.titre
            elide: Text.ElideRight
            color: Theme.retro ? Theme.etiquette : Theme.texte
            font.family: Theme.police
            font.pixelSize: Theme.retro ? 11 : 14
            font.weight: Font.DemiBold
            font.letterSpacing: Theme.retro ? 1.6 : 0
        }
        Text {
            id: texteDetail
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: socle.detail
            color: socle.alerte ? Theme.alerte : (Theme.retro ? Theme.encre : Theme.discret)
            font.family: Theme.police
            font.pixelSize: Theme.retro ? 11 : 12
            font.weight: Font.DemiBold
        }
    }
    Item {
        id: zone
        x: socle.marge
        y: socle.avecTitre ? 39 : socle.marge
        width: parent.width - 2 * x
        height: parent.height - y - socle.marge - (Theme.retro ? 6 : 0)
    }
}
