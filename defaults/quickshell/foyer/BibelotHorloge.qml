// Géré par Foyer. Bibelot « Horloge » : l'heure en grand, la date si la place le permet.
import QtQuick
import Quickshell

SocleBibelot {
    id: moi
    readonly property bool avecDate: height >= 130
    SystemClock { id: horloge; precision: SystemClock.Minutes }
    readonly property date t: horloge.date || new Date()
    Text {
        id: heure
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; bottom: moi.avecDate ? date_.top : parent.bottom }
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        fontSizeMode: Text.Fit
        minimumPixelSize: 20
        text: Qt.formatTime(moi.t, "HH:mm")
        color: Theme.encreModule
        font.family: Theme.police
        font.pixelSize: 220
        font.weight: Font.DemiBold
        font.letterSpacing: -2
    }
    Text {
        id: date_
        visible: moi.avecDate
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        height: 20
        text: { const s = moi.t.toLocaleDateString(Qt.locale(Langue.locale), "dddd d MMMM"); return Theme.retro ? s.toUpperCase() : s; }
        color: Theme.paleModule
        font.family: Theme.police
        font.pixelSize: Theme.retro ? 11 : 14
        font.weight: Theme.retro ? Font.DemiBold : Font.Normal
        font.letterSpacing: Theme.retro ? 1.8 : 0
    }
}
