// Géré par Foyer. Réglages › Agendas. Les données et les actions sont dans
// Reglages.qml (propriété « reglages ») ; ce fichier ne fait que l'affichage.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "Disposition.js" as Disposition
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "Icones.js" as Icones

ColumnLayout {
    required property var reglages
    spacing: 8
    Repeater {
        model: reglages.agendas
        delegate: Rectangle {
            id: ligneAg
            required property var modelData
            property bool choixCouleur: false
            Layout.fillWidth: true
            implicitHeight: colonneAg.implicitHeight + 20
            radius: 16
            color: Theme.plaque(0.045)
            border.width: Theme.retro ? 1 : 0; border.color: Theme.moduleBord
            ColumnLayout {
                id: colonneAg
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 14
                anchors.rightMargin: 10
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    // Couleur de l'agenda : un clic propose les autres
                    Rectangle {
                        implicitWidth: 18
                        implicitHeight: 18
                        radius: 9
                        color: ligneAg.modelData.couleur || Theme.accent
                        border.width: ligneAg.choixCouleur ? 2 : 0
                        border.color: Theme.texte
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -8
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ligneAg.choixCouleur = !ligneAg.choixCouleur
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: ligneAg.modelData.nom
                            color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; font.weight: Font.Medium
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            readonly property var m: ligneAg.modelData
                            text: m.source + (m.modifiable ? "" : Langue.t(" · lecture seule"))
                            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }
                    Bouton {
                        visible: !!ligneAg.modelData.branchement
                        texte: Langue.t("Débrancher")
                        onClic: reglages.agirCmd([reglages.outilAgenda, "retirer", ligneAg.modelData.branchement], () => reglages.lireAgendas())
                    }
                }
                // Palette (couleurs douces, lisibles sur les thèmes clairs et sombres)
                Flow {
                    visible: ligneAg.choixCouleur
                    Layout.fillWidth: true
                    Layout.leftMargin: 30
                    spacing: 8
                    Repeater {
                        model: ["#e8875a", "#e08a8a", "#d9b26a", "#9cc48f", "#8fc3bd", "#8fa8c8", "#b59ae6", "#c9a0c0", "#a8a29a"] // couleur fixe : palette des agendas
                        delegate: Rectangle {
                            required property string modelData
                            width: 22
                            height: 22
                            radius: 11
                            color: modelData                         // couleur fixe : choix proposé
                            border.width: String(ligneAg.modelData.couleur).toLowerCase() === modelData ? 2 : 0
                            border.color: Theme.texte
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ligneAg.choixCouleur = false;
                                    reglages.agirCmd([reglages.outilAgenda, "couleur", ligneAg.modelData.id, parent.modelData], () => reglages.lireAgendas());
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    RowLayout {
        Layout.topMargin: 4
        Bouton {
            texte: Langue.t("Brancher un agenda")
            plein: true
            onClic: reglages.terminal(Langue.t("Brancher un agenda"), ["foyer", "agenda", "brancher"])
        }
        Bouton {
            texte: Langue.t("Synchroniser maintenant")
            onClic: reglages.agirCmd([reglages.outilAgenda, "synchroniser", "--silencieux"], () => reglages.lireAgendas())
        }
    }
    Text {
        Layout.fillWidth: true
        text: Langue.t("Lien iCal (emploi du temps de l'école ou du travail, agenda partagé) : lecture seule. Compte CalDAV (Nextcloud, Google, iCloud, Infomaniak…) : lecture et écriture. Mise à jour toutes les 15 minutes.")
        color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
        wrapMode: Text.Wrap
    }
}
