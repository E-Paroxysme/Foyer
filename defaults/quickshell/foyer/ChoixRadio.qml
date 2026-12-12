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
            implicitWidth: 14; implicitHeight: 14; radius: 7
            color: radio.pris ? Theme.accent : "transparent"
            border.width: 2
            border.color: radio.pris ? Theme.accent : Qt.rgba(Theme.texte.r, Theme.texte.g, Theme.texte.b, 0.35)
        }
        Text { Layout.fillWidth: true; text: radio.texte; color: Theme.texte; font.family: Theme.police; font.pixelSize: 13; elide: Text.ElideRight }
    }
    MouseArea { id: zoneRadio; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: radio.clic() }
}
