// Géré par Foyer. Bulle d'aide au survol (nom d'une touche réduite à son icône),
// aux couleurs du thème. Elle s'affiche par-dessus tout le panneau (pas coupée
// par le module).
//   InfoBulle { visible: survol.hovered; text: "Ne pas déranger · coupé" }
import QtQuick
import QtQuick.Controls

ToolTip {
    id: bulle
    delay: 400
    timeout: 5000
    padding: 0
    margins: 8                          // reste dans l'écran, même au bord droit
    property real largeurMax: 300
    y: -implicitHeight - 6
    x: (parent ? parent.width : 0) / 2 - implicitWidth / 2
    contentItem: Text {
        width: Math.min(implicitWidth, bulle.largeurMax)
        wrapMode: Text.Wrap
        leftPadding: 9
        rightPadding: 9
        topPadding: 5
        bottomPadding: 5
        text: bulle.text
        color: Theme.retro ? Theme.surSombre : Theme.texte
        font.family: Theme.policeEtiquette
        font.pixelSize: 11
        font.letterSpacing: Theme.retro ? 0.6 : 0
    }
    background: Rectangle {
        radius: 7
        color: Theme.retro ? Theme.toucheSombre : Theme.panneau
        border.width: 1
        border.color: Theme.retro ? Theme.toucheSombreBord : Theme.trait
    }
}
