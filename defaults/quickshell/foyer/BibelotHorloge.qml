// Géré par Foyer. Bibelot « Horloge » : l'heure en grand, la date si la place le
// permet. En Atelier, un réveil à volets : deux plaquettes noires qui basculent.
import QtQuick
import Quickshell

SocleBibelot {
    id: moi
    readonly property bool avecDate: height >= 130
    marge: Theme.retro ? 14 : 16
    SystemClock { id: horloge; precision: SystemClock.Minutes }
    readonly property date t: horloge.date || new Date()

    Item {
        id: heure
        width: parent.width
        height: parent.height - (moi.avecDate ? date_.height + (Theme.retro ? 6 : 0) : 0)
        Row {
            visible: Theme.retro
            anchors.centerIn: parent
            spacing: 10
            // Plaquettes presque carrées, même quand le bibelot est très large
            readonly property real cote: Math.min((heure.width - spacing) / 2, heure.height * 1.25)
            Volet { width: parent.cote; height: Math.min(heure.height, parent.cote * 1.05); valeur: Qt.formatTime(moi.t, "HH") }
            Volet { width: parent.cote; height: Math.min(heure.height, parent.cote * 1.05); valeur: Qt.formatTime(moi.t, "mm") }
        }
        Text {
            visible: !Theme.retro
            anchors.fill: parent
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
    }
    Text {
        id: date_
        visible: moi.avecDate
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        height: Theme.retro ? 14 : 20
        text: { const s = moi.t.toLocaleDateString(Qt.locale(Langue.locale), "dddd d MMMM"); return Theme.retro ? s.toUpperCase() : s; }
        color: Theme.paleModule
        font.family: Theme.police
        font.pixelSize: Theme.retro ? 11 : 14
        font.weight: Theme.retro ? Font.DemiBold : Font.Normal
        font.letterSpacing: Theme.retro ? 1.8 : 0
    }
}
