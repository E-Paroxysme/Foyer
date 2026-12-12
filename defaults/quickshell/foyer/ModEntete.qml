// Géré par Foyer. En-tête du hub : heure, date, batterie, bouton d'arrêt (quatre styles).
// Contenu du module ; le cadre (ModuleHub : taille, glisser-déposer) reste dans Hub.qml.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "Disposition.js" as Disposition

ColumnLayout {
    id: contenuMod
    required property var hub
    required property var mod          // le ModuleHub qui le contient (cran, largeur, style…)
    Layout.fillWidth: true
    spacing: 0
    RowLayout {
        visible: Theme.retro
        Layout.fillWidth: true
        spacing: 16
        ColumnLayout {
            // Très étroit : « FOYER » s'efface (l'horloge et l'arrêt restent)
            visible: mod.cran > 0 || mod.width >= 290
            spacing: 5
            Layout.alignment: Qt.AlignBottom
            Layout.bottomMargin: 4
            Row {
                spacing: 8
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    height: 8
                    radius: 4
                    color: Theme.accent
                }
                Text {
                    text: "FOYER"
                    color: Theme.encre
                    font.family: Theme.policeMono
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    font.letterSpacing: 3
                }
            }
            Text {
                visible: mod.cran > 0
                text: Langue.t("BUREAU ") + (Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1)
                color: Theme.etiquette
                font.family: Theme.policeMono
                font.pixelSize: 10
                font.letterSpacing: 1.5
            }
        }
        Item { Layout.fillWidth: true }
        Text {
            text: Qt.formatDateTime(hub.maintenant, "HH:mm")
            color: Theme.encre
            font.family: Theme.policeMono
            // Taille du cran, réduite si l'en-tête est étroite : la date et
            // la batterie, à droite, gardent leur place.
            font.pixelSize: Math.min([36, 60, 88][mod.cran],
                                     Math.max(28, (mod.width - 160 - (mod.cran > 0 ? 150 : 0)) / 2.9))
            font.weight: Font.Medium
            font.letterSpacing: mod.cran === 0 ? -1.5 : -3
        }
        ColumnLayout {
            visible: mod.cran > 0
            spacing: 6
            Layout.alignment: Qt.AlignBottom
            Layout.bottomMargin: 6
            Layout.minimumWidth: 120
            Text {
                Layout.alignment: Qt.AlignRight
                text: Qt.locale(Langue.locale).toString(hub.maintenant, "ddd d MMM").replace(/\./g, "").toUpperCase()
                color: zoneDateRetro.containsMouse ? Theme.accentClair : Theme.encre
                font.family: Theme.policeMono
                font.pixelSize: 12
                font.letterSpacing: 2
                MouseArea {
                    id: zoneDateRetro
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: hub.ouvrirCalendrier()
                }
            }
            Row {
                Layout.alignment: Qt.AlignRight
                spacing: 3
                visible: UPower.displayDevice && UPower.displayDevice.isLaptopBattery
                readonly property real niveau: UPower.displayDevice ? UPower.displayDevice.percentage : 0
                Repeater {
                    model: 5
                    delegate: Rectangle {
                        required property int index
                        width: 9
                        height: 12
                        radius: 2
                        color: index < Math.ceil(parent.niveau * 5) ? (parent.niveau < 0.15 ? Theme.zoneRouge : Theme.encre) : Theme.ledEteinte
                    }
                }
                Text {
                    leftPadding: 4
                    text: Math.round(parent.niveau * 100) + "%" + (UPower.onBattery ? "" : " ⚡")
                    color: Theme.etiquette
                    font.family: Theme.policeMono
                    font.pixelSize: 11
                }
            }
        }
        BoutonArret {
            hub: contenuMod.hub
            Layout.alignment: Qt.AlignTop
        }
    }

    // En-tête « compacte » : petite heure, date cliquable, batterie
    RowLayout {
        visible: !Theme.retro && mod.style === "compacte"
        Layout.fillWidth: true
        spacing: 14
        Text {
            text: Qt.formatDateTime(hub.maintenant, "HH:mm")
            color: Theme.texte
            font.family: Theme.police
            font.pixelSize: mod.cran === 0 ? 26 : 34
            font.weight: Font.Bold
            font.letterSpacing: -1.2
        }
        DateCliquable {
            Layout.fillWidth: true
            date: hub.maintenant
            onClic: hub.ouvrirCalendrier()
        }
        Batterie {}
        BoutonArret { hub: contenuMod.hub }
    }

    // En-tête « ligne » : date à gauche, heure au centre, batterie à droite
    Item {
        visible: !Theme.retro && mod.style === "ligne"
        Layout.fillWidth: true
        Layout.preferredHeight: 62
        DateCliquable {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8
            date: hub.maintenant
            onClic: hub.ouvrirCalendrier()
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            text: Qt.formatDateTime(hub.maintenant, "HH:mm")
            color: Theme.texte
            font.family: Theme.police
            font.pixelSize: 60
            font.weight: Font.Bold
            font.letterSpacing: -2.4
        }
        Batterie {
            anchors.right: arretLigne.left
            anchors.rightMargin: 10
            anchors.verticalCenter: arretLigne.verticalCenter
        }
        BoutonArret {
            id: arretLigne
            hub: contenuMod.hub
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
        }
    }

    // En-tête « centrée » : grande heure, date et batterie dessous
    ColumnLayout {
        visible: !Theme.retro && mod.style === "centree"
        Layout.fillWidth: true
        spacing: 4
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 0
            BoutonArret {
                hub: contenuMod.hub
                anchors.right: parent.right
                anchors.top: parent.top
            }
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Qt.formatDateTime(hub.maintenant, "HH") + "<font color='" + Theme.accent + "'>:</font>" + Qt.formatDateTime(hub.maintenant, "mm")
            textFormat: Text.StyledText
            color: Theme.texte
            font.family: Theme.police
            font.pixelSize: mod.cran === 2 ? 100 : 80
            font.weight: Font.Bold
            font.letterSpacing: -3
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 10
            DateCliquable {
                majuscules: true
                date: hub.maintenant
                onClic: hub.ouvrirCalendrier()
            }
            Batterie {}
        }
    }
}
