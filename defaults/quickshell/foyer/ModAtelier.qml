// Géré par Foyer. Module « atelier » du hub : touches au choix (mixeur, radio, calcul…), réordonnables en mode édition.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "Disposition.js" as Disposition

ColumnLayout {
    id: contenuMod
    required property var hub
    required property var mod          // le ModuleHub qui le contient (cran, largeur)
    Layout.fillWidth: true
    spacing: 0
    // Rangées centrées, la dernière aussi quand elle est incomplète
    GrilleCentree {
        id: grilleBas
        visible: !hub.enRecherche
        Layout.fillWidth: true
        readonly property real hauteur: [34, 40, 54][mod.cran]
        colonnes: Math.max(2, Math.min(hub.touchesBasVisibles.length, Math.floor((width + 10) / ([46, 78, 92][mod.cran] + 10))))
        nombre: hub.touchesBasVisibles.length
        espaceH: Theme.retro ? 10 : 8
        espaceV: 8
        Repeater {
            model: hub.touchesBasVisibles
            delegate: Item {
                id: toucheBas
                required property var modelData
                required property int index
                opacity: hub.tuileGlissee === index && hub.genreGlisse === "atelier" ? 0.4 : 1
                x: grilleBas.xDe(index)
                y: grilleBas.yDe(index)
                width: grilleBas.case_
                height: grilleBas.hauteur
                implicitHeight: grilleBas.hauteur
                Touche {
                    visible: Theme.retro
                    anchors.fill: parent
                    texte: mod.cran === 0 ? "" : toucheBas.modelData.texte
                    trace: toucheBas.modelData.trace
                    tailleIcone: [16, 14, 18][mod.cran]
                    tailleTexte: mod.cran === 2 ? 11 : 10
                    led: !!toucheBas.modelData.led
                    allumee: !!toucheBas.modelData.led && Radio.enEcoute
                    onClic: hub.actionBas(toucheBas.modelData.id)
                }
                Rectangle {
                    visible: !Theme.retro
                    anchors.fill: parent
                    radius: Theme.arrondiLigne
                    color: zoneBas.containsMouse ? Theme.carteChoisie : Theme.carte
                    border.width: 1
                    border.color: Theme.trait
                    Row {
                        anchors.centerIn: parent
                        spacing: 7
                        Icone {
                            anchors.verticalCenter: parent.verticalCenter
                            trace: toucheBas.modelData.trace
                            taille: mod.cran === 2 ? 18 : 15
                            couleur: Theme.accentTexte
                        }
                        Text {
                            visible: mod.cran > 0
                            anchors.verticalCenter: parent.verticalCenter
                            text: toucheBas.modelData.nom
                            color: Theme.texte
                            font.family: Theme.police
                            font.pixelSize: mod.cran === 2 ? 13 : 12
                            font.weight: Font.Medium
                        }
                    }
                    MouseArea {
                        id: zoneBas
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: hub.actionBas(toucheBas.modelData.id)
                    }
                }
                // Mode édition : glisser pour réordonner, ✕ pour retirer
                TuileEdition {
                    anchors.fill: parent
                    racine: hub
                    index: toucheBas.index
                    grille: grilleBas
                    genre: "atelier"
                }
            }
        }
    }
    // Mode édition : les touches qu'on peut ajouter à l'atelier
    ColumnLayout {
        visible: hub.edition && hub.touchesAjoutables.length > 0
        Layout.fillWidth: true
        Layout.topMargin: 12
        spacing: 6
        Text {
            text: Theme.retro ? Langue.t("AJOUTER UNE TOUCHE") : Langue.t("Ajouter une touche")
            color: Theme.paleModule
            font.family: Theme.policeEtiquette
            font.pixelSize: 10
            font.letterSpacing: Theme.retro ? 1.5 : 0
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: hub.touchesAjoutables
                delegate: Rectangle {
                    id: ajoutBas
                    required property var modelData
                    width: rangAjout.implicitWidth + 20
                    height: 30
                    radius: 8
                    color: zoneAjout.containsMouse ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.2) : Theme.fondCreux
                    border.width: 1
                    border.color: zoneAjout.containsMouse ? Theme.accent : Theme.bordModule
                    Row {
                        id: rangAjout
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "+"
                            color: Theme.accentTexte
                            font.pixelSize: 14
                            font.weight: Font.Bold
                        }
                        Icone {
                            anchors.verticalCenter: parent.verticalCenter
                            trace: ajoutBas.modelData.trace
                            taille: 14
                            couleur: Theme.encreModule
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Theme.retro ? ajoutBas.modelData.texte : ajoutBas.modelData.nom
                            color: Theme.encreModule
                            font.family: Theme.policeEtiquette
                            font.pixelSize: 10
                            font.letterSpacing: Theme.retro ? 1 : 0
                        }
                    }
                    MouseArea {
                        id: zoneAjout
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: hub.ajouterTouche(ajoutBas.modelData.id)
                    }
                }
            }
        }
    }
}
