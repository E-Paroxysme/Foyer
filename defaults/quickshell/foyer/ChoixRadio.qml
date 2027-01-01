// Géré par Foyer. Élément des réglages (ChoixRadio).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Rectangle {
    id: radio
    property string texte
    property bool pris
    signal clic
    Layout.fillWidth: true
    implicitHeight: 36
    radius: 10
    color: pris ? Theme.voile(0.07) : (zoneRadio.containsMouse ? Theme.voile(0.04) : "transparent")
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10
        Rectangle {
            // Atelier : un voyant
            implicitWidth: Theme.retro ? 10 : 14; implicitHeight: implicitWidth; radius: width / 2
            color: radio.pris ? Theme.accent : (Theme.retro ? Theme.ledEteinte : "transparent")
            Rectangle { visible: Theme.retro && radio.pris; anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: Theme.accent; opacity: 0.22 }
            border.width: Theme.retro ? 0 : 2
            border.color: radio.pris ? Theme.accent : Qt.rgba(Theme.texte.r, Theme.texte.g, Theme.texte.b, 0.35)
        }
        Text { Layout.fillWidth: true; text: radio.texte; color: Theme.texte; font.family: Theme.police; font.pixelSize: 13; elide: Text.ElideRight }
    }
    MouseArea { id: zoneRadio; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: radio.clic() }
}
