// Géré par Foyer. Menu du clic droit dans le hub : « Modifier le hub », « Réglages du hub ».
import QtQuick
import QtQuick.Layouts
import "Disposition.js" as Disposition

Rectangle {
    required property var hub
    id: menuHub
    visible: false
    z: 30
    width: 236
    height: colMenu.implicitHeight + 12
    radius: 12
    color: Theme.retro ? Theme.toucheHaut : Theme.panneau
    border.width: 1
    border.color: Theme.bordTouche
    function montrer(p) {
        x = Math.min(p.x, parent.width - width - 8);
        y = Math.min(p.y, parent.height - height - 8);
        visible = true;
    }
    Column {
        id: colMenu
        x: 6
        y: 6
        width: parent.width - 12
        Repeater {
            model: [[Langue.t("Modifier le hub"), Langue.t("Super+Maj+E"), "modifier"], [Langue.t("Réglages du hub"), "", "reglages"]]
            delegate: Rectangle {
                required property var modelData
                width: colMenu.width
                height: 34
                radius: 8
                color: zoneMenu.containsMouse ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) : "transparent"
                Text {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: (Theme.retro ? "▸ " : "") + modelData[0]
                    color: Theme.encreModule
                    font.family: Theme.police
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData[1]
                    color: Theme.paleModule
                    font.family: Theme.policeMono
                    font.pixelSize: 10
                }
                MouseArea {
                    id: zoneMenu
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        menuHub.visible = false;
                        if (modelData[2] === "modifier")
                            hub.modifier();
                        else
                            hub.ouvrirPersonnaliser();
                    }
                }
            }
        }
    }
}
