// Géré par Foyer. Bouton d'arrêt du coin de l'en-tête du hub : ouvre le menu
// verrouiller / déconnecter / veille / redémarrer / éteindre (Securite.qml, le
// même que Ctrl+Alt+Suppr, avec confirmation). Toujours au même endroit, quelle
// que soit la disposition, comme sur les autres bureaux.
import QtQuick

Item {
    id: arret
    required property var hub
    implicitWidth: 34
    implicitHeight: 34

    function ouvrir() {
        hub.actionBas("arret");
    }

    // Atelier : petite touche sombre en relief
    Touche {
        visible: Theme.retro
        anchors.fill: parent
        arrondi: 8
        sombre: true
        trace: arret.hub.traceArret
        tailleIcone: 16
        onClic: arret.ouvrir()
    }
    // Autres thèmes : bouton rond discret, qui se colore au survol
    Rectangle {
        visible: !Theme.retro
        anchors.fill: parent
        radius: width / 2
        color: zone.containsMouse ? Theme.carteChoisie : "transparent"
        border.width: 1
        border.color: zone.containsMouse ? Theme.accent : Theme.trait
        Icone {
            anchors.centerIn: parent
            trace: arret.hub.traceArret
            taille: 16
            couleur: zone.containsMouse ? Theme.accent : Theme.discret
        }
        MouseArea {
            id: zone
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: arret.ouvrir()
        }
    }
}
