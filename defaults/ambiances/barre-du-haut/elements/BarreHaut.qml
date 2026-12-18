// Ambiance « Barre du haut » : exemple d'élément sur mesure. Une ambiance peut
// apporter autant de fichiers .qml qu'elle veut dans elements/ ; chacun est
// chargé par l'interface (shell.qml) tant que l'ambiance est active.
// « import "../.." » donne accès aux types de Foyer (Theme, Langue, Icone…).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.UPower
import "../.."

PanelWindow {
    id: barre
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: 32
    // Place réservée en haut de l'écran : les fenêtres se rangent dessous.
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 32
    aboveWindows: true
    color: "transparent"
    WlrLayershell.namespace: "foyer-barre"
    WlrLayershell.layer: WlrLayer.Top

    SystemClock {
        id: horloge
        precision: SystemClock.Minutes
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.panneau
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 1
            color: Theme.trait
        }
    }

    // Bureaux : un rond par bureau, l'actuel en accent
    Row {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        Repeater {
            model: (Hyprland.workspaces ? Hyprland.workspaces.values : []).filter(w => w.id > 0).sort((a, b) => a.id - b.id)
            delegate: Rectangle {
                required property var modelData
                readonly property bool actuel: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === modelData.id
                width: actuel ? 26 : 18
                height: 18
                radius: 9
                color: actuel ? Theme.accent : Theme.carteChoisie
                Behavior on width { NumberAnimation { duration: Theme.duree / 2 } }
                Text {
                    anchors.centerIn: parent
                    text: parent.modelData.id
                    color: parent.actuel ? Theme.surAccent : Theme.discret
                    font.family: Theme.policeMono
                    font.pixelSize: 10
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + parent.modelData.id + " })")
                }
            }
        }
    }

    // Fenêtre active
    Text {
        anchors.centerIn: parent
        width: Math.min(implicitWidth, barre.width * 0.4)
        elide: Text.ElideRight
        text: ToplevelManager.activeToplevel ? ToplevelManager.activeToplevel.title : ""
        color: Theme.texte
        font.family: Theme.police
        font.pixelSize: 12
    }

    // Batterie et heure ; clic sur l'heure : le hub
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14
        Text {
            visible: UPower.displayDevice && UPower.displayDevice.isLaptopBattery
            text: UPower.displayDevice ? Math.round(UPower.displayDevice.percentage * 100) + " %" : ""
            color: Theme.discret
            font.family: Theme.policeMono
            font.pixelSize: 12
        }
        Text {
            text: horloge.date.toLocaleString(Qt.locale(Langue.code === "en" ? "en_GB" : "fr_FR"), "ddd d  HH:mm")
            color: Theme.texte
            font.family: Theme.policeMono
            font.pixelSize: 12
            font.weight: Font.Medium
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Quickshell.execDetached(["qs", "-c", "foyer", "ipc", "call", "hub", "basculer"])
            }
        }
    }
}
