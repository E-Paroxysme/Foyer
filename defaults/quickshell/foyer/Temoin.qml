// Géré par Foyer. Témoin de la pastille (micro, caméra, partage d'écran…).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Rectangle {
    id: temoin
    property string libelle
    property color couleur
    property string applis
    property bool sombre: true           // texte foncé sur couleur vive
    property bool cliquable: false
    property bool disquette: false       // clé USB / disque : petite disquette
    property color teinteDisquette: Theme.accent
    signal clic
    implicitWidth: texteTemoin.implicitWidth + 18 + (disquette ? 16 : 0)
    implicitHeight: 22
    radius: 11
    color: couleur
    // Disquette : coque, volet métallique, étiquette (orange pour une clé)
    Item {
        visible: temoin.disquette
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 13
        height: 13
        Rectangle { anchors.fill: parent; radius: 1.5; color: "transparent"; border.width: 1.4; border.color: Theme.texte }
        Rectangle { x: 3; y: 0; width: 6; height: 4.5; color: "transparent"; border.width: 1.2; border.color: Theme.texte }
        Rectangle { x: 2.5; y: 7; width: 8; height: 5; color: temoin.teinteDisquette }
    }
    Text {
        id: texteTemoin
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: temoin.disquette ? 8 : 0
        text: (temoin.disquette ? "" : "● ") + parent.libelle
        color: temoin.sombre ? Theme.surAccent : Theme.texte
        font.pixelSize: 11
        font.weight: Font.Bold
    }
    MouseArea {
        anchors.fill: parent
        enabled: temoin.cliquable
        cursorShape: Qt.PointingHandCursor
        onClicked: temoin.clic()
    }
}
