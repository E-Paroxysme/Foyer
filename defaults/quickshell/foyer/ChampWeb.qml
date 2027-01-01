// Géré par Foyer. Élément des réglages (ChampWeb).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

TextField {
    property string indication
    placeholderText: indication
    placeholderTextColor: Theme.discret
    color: Theme.texte
    font.family: Theme.police
    font.pixelSize: 13
    implicitHeight: 36
    leftPadding: 10
    background: Rectangle {
        radius: 10
        color: Theme.retro ? Theme.creux : Theme.voile(0.06)
        border.width: parent.activeFocus ? 2 : 1
        border.color: parent.activeFocus ? Theme.accent : (Theme.retro ? Theme.toucheBord : Theme.trait)
    }
}
