// Géré par Foyer. Barre du haut du mode édition du hub : position, + MODULE, PAR DÉFAUT, TERMINER.
import QtQuick
import QtQuick.Layouts
import "Disposition.js" as Disposition

Rectangle {
    required property var hub
    id: barreEdition
    visible: hub.edition
    Layout.fillWidth: true
    implicitHeight: colEdition.implicitHeight + 24
    radius: Theme.arrondiModule
    color: Theme.retro ? Theme.toucheSombre : Theme.carteChoisie
    border.width: 1
    border.color: Theme.accent
    ColumnLayout {
        id: colEdition
        x: 14
        y: 12
        width: parent.width - 28
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Rectangle {
                Layout.preferredWidth: 8
                Layout.preferredHeight: 8
                radius: 4
                color: Theme.accent
            }
            Text {
                text: Langue.t("MODE ÉDITION")
                color: Theme.retro ? Theme.surSombre : Theme.texte
                font.family: Theme.policeMono
                font.pixelSize: 12
                font.weight: Font.DemiBold
                font.letterSpacing: 2.5
            }
            Item { Layout.fillWidth: true }
            Repeater {
                model: [[Langue.t("+ MODULE"), "module"], [Langue.t("PAR DÉFAUT"), "defaut"], [Langue.t("TERMINER"), "terminer"]]
                delegate: Item {
                    id: actEd
                    required property var modelData
                    implicitWidth: Theme.retro ? Math.max(70, txtEd.implicitWidth + 26) : btnEd.implicitWidth
                    implicitHeight: 32
                    Text { id: txtEd; visible: false; text: actEd.modelData[0]; font.family: Theme.policeMono; font.pixelSize: 10; font.letterSpacing: 1.2 }
                    Touche {
                        visible: Theme.retro
                        anchors.fill: parent
                        arrondi: 8
                        texte: actEd.modelData[0]
                        tailleTexte: 10
                        accent: actEd.modelData[1] === "terminer"
                        onClic: hub.actionEdition(actEd.modelData[1])
                    }
                    Bouton {
                        id: btnEd
                        visible: !Theme.retro
                        anchors.fill: parent
                        texte: actEd.modelData[0].charAt(0) + actEd.modelData[0].slice(1).toLowerCase()
                        plein: actEd.modelData[1] === "terminer"
                        onClic: hub.actionEdition(actEd.modelData[1])
                    }
                }
            }
        }
        // Position du hub à l'écran
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Text {
                text: Langue.t("POSITION")
                color: Theme.retro ? Theme.paleSurSombre : Theme.discret
                font.family: Theme.policeMono
                font.pixelSize: 10
                font.letterSpacing: 1.5
                Layout.rightMargin: 4
            }
            Repeater {
                model: [["centre", Langue.t("CENTRE")], ["gauche", Langue.t("GAUCHE")], ["droite", Langue.t("DROITE")], ["store", Langue.t("HAUT")], ["large", Langue.t("LARGE")]]
                delegate: Item {
                    id: posEd
                    required property var modelData
                    readonly property bool choisie: hub.position === modelData[0]
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: 30
                    Touche {
                        visible: Theme.retro
                        anchors.fill: parent
                        arrondi: 7
                        texte: posEd.modelData[1]
                        tailleTexte: 9
                        led: true
                        allumee: posEd.choisie
                        onClic: hub.choisirPosition(posEd.modelData[0])
                    }
                    Rectangle {
                        visible: !Theme.retro
                        anchors.fill: parent
                        radius: 8
                        color: posEd.choisie ? Theme.accent : (zonePos.containsMouse ? Theme.carteChoisie : Theme.carte)
                        Text {
                            anchors.centerIn: parent
                            text: posEd.modelData[1].charAt(0) + posEd.modelData[1].slice(1).toLowerCase()
                            color: posEd.choisie ? Theme.surAccent : Theme.texte
                            font.family: Theme.police
                            font.pixelSize: 12
                        }
                        MouseArea {
                            id: zonePos
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: hub.choisirPosition(posEd.modelData[0])
                        }
                    }
                }
            }
        }
        Text {
            Layout.fillWidth: true
            text: Langue.t("Glisse un module : sur le côté d'un autre pour les mettre côte à côte (3 au plus), au-dessus ou en dessous pour le mettre seul sur sa ligne. Poignée en bas à droite : vers le bas petit / normal / grand, vers la droite plus large. ✕ le range dans le tiroir.")
            wrapMode: Text.WordWrap
            color: Theme.retro ? Theme.paleSurSombre : Theme.discret
            font.family: Theme.police
            font.pixelSize: 12
        }
    }
}
