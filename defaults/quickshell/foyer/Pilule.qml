// Géré par Foyer. Petit bouton arrondi de la pastille (actions des notifications…).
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
    property string libelle
    property bool actif: false
    signal clic
    implicitWidth: textePilule.implicitWidth + 24
    implicitHeight: 30
    radius: Theme.retro ? 8 : 15
    color: actif ? Theme.accent : (Theme.retro ? Theme.toucheBas : Theme.bouton)
    border.width: Theme.retro ? 1 : 0
    border.color: actif ? Theme.accentFonce : Theme.toucheBord
    Text {
        id: textePilule
        anchors.centerIn: parent
        text: parent.libelle
        color: parent.actif ? Theme.surAccent : Theme.texte
        font.family: Theme.police
        font.pixelSize: 12
        font.weight: Font.Medium
    }
    MouseArea {
        anchors.fill: parent
        onClicked: parent.clic()
    }
}
