// Géré par Foyer. Élément des réglages (Lien).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Text {
    id: lien
    property string texte
    signal clic
    text: texte
    color: Theme.accentTexte
    font.family: Theme.police
    font.pixelSize: 13
    font.weight: Font.Medium
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: lien.clic() }
}
