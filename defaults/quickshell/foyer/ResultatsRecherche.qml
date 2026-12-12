// Géré par Foyer. Résultats de la recherche du hub (applications, réglages,
// calculs, fichiers…), sous la barre de recherche (qui reste dans Hub.qml :
// tout le clavier du hub passe par elle).
import QtQuick
import QtQuick.Layouts
import Quickshell
import "Icones.js" as Icones

Item {
    id: resultats
    required property var hub
    required property var mod

    Layout.fillWidth: true
    Layout.preferredHeight: hub.enRecherche ? listeResultats.implicitHeight : 0
    Layout.topMargin: hub.enRecherche ? 12 : 0
    clip: true
    opacity: hub.enRecherche ? 1 : 0
    // Pas d'animation de hauteur ici : elle refaisait le placement
    // de tous les modules à chaque image pendant la frappe. La
    // hauteur change d'un coup, les modules du dessous glissent
    // (x/y animés, sans recalcul de mise en page) et les
    // résultats apparaissent en fondu.
    Behavior on opacity {
        NumberAnimation { duration: Theme.duree * 0.6 }
    }

    ColumnLayout {
        id: listeResultats
        width: parent.width
        spacing: 2

        Repeater {
            model: hub.resultats
            delegate: ColumnLayout {
                id: res
                required property var modelData
                required property int index
                readonly property bool choisi: index === hub.selection
                Layout.fillWidth: true
                spacing: 2

                Text {
                    visible: res.index === 0 || hub.resultats[res.index - 1].groupe !== res.modelData.groupe
                    text: res.modelData.groupe.toUpperCase()
                    color: Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.6
                    Layout.leftMargin: 10
                    Layout.topMargin: res.index === 0 ? 2 : 10
                    Layout.bottomMargin: 2
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46
                    radius: Theme.arrondiLigne
                    color: res.choisi ? Theme.carteChoisie : (zoneRes.containsMouse ? Theme.carte : "transparent")
                    border.width: res.choisi ? 2 : 0
                    border.color: Theme.accent

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 14
                        spacing: 12
                        Item {
                            Layout.preferredWidth: 26
                            Layout.preferredHeight: 26
                            Rectangle {
                                anchors.fill: parent
                                visible: res.modelData.genre === "calcul" || res.modelData.genre === "web"
                                radius: 8
                                color: res.modelData.genre === "calcul" ? Theme.accent : Theme.bouton
                                Text {
                                    anchors.centerIn: parent
                                    text: res.modelData.genre === "calcul" ? "=" : "↗"
                                    color: res.modelData.genre === "calcul" ? Theme.surAccent : Theme.texte
                                    font.pixelSize: 14
                                    font.weight: Font.Bold
                                }
                            }
                            Text {
                                anchors.centerIn: parent
                                visible: res.modelData.genre !== "calcul" && res.modelData.genre !== "web" && hub.estGlyphe(res.modelData.icone)
                                text: res.modelData.icone
                                font.pixelSize: 20
                            }
                            Icone {
                                anchors.centerIn: parent
                                visible: !!res.modelData.trace
                                trace: res.modelData.trace || ""
                                taille: 22
                                couleur: Theme.accentClair
                            }
                            Image {
                                anchors.fill: parent
                                visible: !res.modelData.trace && res.modelData.genre !== "calcul" && res.modelData.genre !== "web" && !hub.estGlyphe(res.modelData.icone)
                                source: visible ? hub.chemin(res.modelData.icone) : ""
                                sourceSize.width: 26
                                sourceSize.height: 26
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: Langue.t(res.modelData.nom)
                                color: Theme.texte
                                font.family: Theme.police
                                font.pixelSize: 15
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            // Passage du document où les mots ont été trouvés
                            Text {
                                visible: !!res.modelData.extrait
                                text: res.modelData.extrait || ""
                                color: Theme.discret
                                font.family: Theme.police
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                        Text {
                            text: Langue.t(res.modelData.detail)
                            color: Theme.discret
                            font.family: Theme.police
                            font.pixelSize: 12
                            elide: Text.ElideMiddle
                            Layout.maximumWidth: 260
                        }
                    }
                    // Clic droit : épingler au hub (appli, fichier, dossier, site)
                    MouseArea {
                        id: zoneRes
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton)
                                hub.epinglerResultat(res.modelData);
                            else
                                hub.activer(res.modelData);
                        }
                    }
                }
            }
        }
    }
}
