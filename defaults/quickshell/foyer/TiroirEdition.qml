// Géré par Foyer. Tiroir du mode édition (modules rangés, à glisser dans le hub) et champ « épingler au hub ».
import QtQuick
import QtQuick.Layouts
import "Disposition.js" as Disposition
import QtQuick.Controls

Rectangle {
    required property var hub
    function viderChamp() {
        champEpingle.text = "";
    }
    id: tiroirEdition
    objectName: "tiroirEdition"
    visible: hub.edition
    Layout.fillWidth: true
    implicitHeight: colTiroir.implicitHeight + 28
    radius: Theme.arrondiModule
    color: Theme.fondCreux
    border.width: hub.glisse !== "" && hub.cibleGlisse && hub.cibleGlisse.zone === "tiroir" ? 2 : 1
    border.color: hub.glisse !== "" && hub.cibleGlisse && hub.cibleGlisse.zone === "tiroir" ? Theme.accent : Theme.bordModule
    ColumnLayout {
        id: colTiroir
        x: 14
        y: 14
        width: parent.width - 28
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: Langue.t("TIROIR")
                color: Theme.encreModule
                font.family: Theme.policeMono
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 2
            }
            Text {
                Layout.fillWidth: true
                text: hub.disp.tiroir.length ? Langue.t("glisse un module dans le hub, ou touche +") : Langue.t("tous les modules sont dans le hub")
                color: Theme.paleModule
                font.family: Theme.police
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: hub.disp.tiroir
                delegate: Rectangle {
                    id: puce
                    required property string modelData
                    readonly property var infos: Disposition.CATALOGUE[modelData]
                    width: Math.min(colPuce.implicitWidth + 50, colTiroir.width)
                    height: 46
                    radius: 10
                    opacity: hub.glisse === modelData ? 0.35 : 1
                    color: zonePuce.containsMouse ? (Theme.retro ? Theme.toucheHaut : Theme.carteChoisie) : (Theme.retro ? Theme.module : Theme.bouton)
                    border.width: 1
                    border.color: zonePuce.containsMouse ? Theme.accent : Theme.bordTouche
                    Column {
                        id: colPuce
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text {
                            text: "⠿ " + Langue.t(puce.infos.nom)
                            color: Theme.encreModule
                            font.family: Theme.policeMono
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1.2
                        }
                        Text {
                            text: Langue.t(puce.infos.aide)
                            color: Theme.paleModule
                            font.family: Theme.police
                            font.pixelSize: 11
                        }
                    }
                    MouseArea {
                        id: zonePuce
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        onPressed: mouse => hub.debutGlisse(puce.modelData, zonePuce, mouse.x, mouse.y)
                        onPositionChanged: mouse => {
                            if (pressed)
                                hub.bougeGlisse(zonePuce, mouse.x, mouse.y);
                        }
                        onReleased: hub.finGlisse()
                        onCanceled: hub.annulerGlisse()
                    }
                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 26
                        height: 26
                        radius: 13
                        color: zonePlus.containsMouse ? Theme.accent : (Theme.retro ? Theme.toucheSombre : Theme.carteChoisie)
                        Text {
                            anchors.centerIn: parent
                            text: "+"
                            color: zonePlus.containsMouse ? Theme.surAccent : Theme.surSombre
                            font.pixelSize: 16
                            font.weight: Font.Bold
                        }
                        MouseArea {
                            id: zonePlus
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: hub.ajouterModule(puce.modelData)
                        }
                    }
                }
            }
        }

        // Épingler au hub : un site, un dossier, un fichier ou une commande
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 4
            implicitHeight: 1
            color: Theme.bordModule
        }
        Text {
            text: Langue.t("ÉPINGLER AU HUB")
            color: Theme.encreModule
            font.family: Theme.policeMono
            font.pixelSize: 11
            font.weight: Font.DemiBold
            font.letterSpacing: 2
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            TextField {
                id: champEpingle
                objectName: "champEpingle"
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                placeholderText: Langue.t("Adresse d'un site, dossier (~/Documents/…) ou commande")
                placeholderTextColor: Theme.discret
                color: Theme.encreModule
                font.family: Theme.police
                font.pixelSize: 13
                leftPadding: 12
                background: Rectangle {
                    radius: 10
                    color: Theme.fondModule
                    border.width: champEpingle.activeFocus ? 2 : 1
                    border.color: champEpingle.activeFocus ? Theme.accent : Theme.bordModule
                }
                onAccepted: hub.epinglerTexte(text)
                Keys.onEscapePressed: hub.echap()
            }
            Item {
                implicitWidth: 104
                implicitHeight: 38
                Touche {
                    visible: Theme.retro
                    anchors.fill: parent
                    arrondi: 9
                    texte: Langue.t("ÉPINGLER")
                    tailleTexte: 10
                    accent: champEpingle.text.trim() !== ""
                    onClic: hub.epinglerTexte(champEpingle.text)
                }
                Bouton {
                    visible: !Theme.retro
                    anchors.fill: parent
                    texte: Langue.t("Épingler")
                    plein: champEpingle.text.trim() !== ""
                    onClic: hub.epinglerTexte(champEpingle.text)
                }
            }
        }
        Text {
            Layout.fillWidth: true
            text: Langue.t("Aussi : clic droit sur une appli (Toutes les applications) ou sur un résultat de recherche ; dans Fichiers, clic droit › Scripts › Épingler au hub. Les touches se réordonnent en les glissant, ✕ les désépingle.")
            wrapMode: Text.WordWrap
            color: Theme.paleModule
            font.family: Theme.police
            font.pixelSize: 11
        }
    }
}
