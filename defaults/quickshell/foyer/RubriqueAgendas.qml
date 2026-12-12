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
            Layout.fillWidth: true
            implicitHeight: 52
            radius: 16
            color: Theme.voile(0.045)
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 10
                spacing: 12
                Rectangle { implicitWidth: 12; implicitHeight: 12; radius: 6; color: ligneAg.modelData.couleur || Theme.accent }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text { text: ligneAg.modelData.nom; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; font.weight: Font.Medium }
                    Text {
                        readonly property var m: ligneAg.modelData
                        text: m.source + (m.modifiable ? "" : Langue.t(" · lecture seule"))
                        color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                    }
                }
                Bouton {
                    visible: !!ligneAg.modelData.branchement
                    texte: Langue.t("Débrancher")
                    onClic: reglages.agirCmd([reglages.outilAgenda, "retirer", ligneAg.modelData.branchement], () => reglages.lireAgendas())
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
