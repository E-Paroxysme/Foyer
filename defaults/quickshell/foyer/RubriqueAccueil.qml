// Géré par Foyer. Réglages › Accueil. Les données et les actions sont dans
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
    spacing: 12
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 82
        radius: Theme.arrondiCarte
        color: Theme.retro ? Theme.fondModule : (zoneCompte.containsMouse ? Theme.carteChoisie : Theme.carte)
        border.width: 1
        border.color: Theme.retro ? (zoneCompte.containsMouse ? Theme.accent : Theme.moduleBord) : Theme.trait
        RowLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 16
            Avatar { taille: 54; nom: zoneCompte.nom; photo: reglages.etat.compte && reglages.etat.compte.photo ? reglages.etat.compte.photoChemin : "" }
            ColumnLayout {
                spacing: 3
                Layout.fillWidth: true
                Text {
                    text: zoneCompte.nom
                    color: Theme.texte
                    font.family: Theme.police
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                }
                Text {
                    text: (zoneCompte.utilisateur ? zoneCompte.utilisateur + " · " : "") + Langue.t("photo, nom, mot de passe")
                    color: Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 13
                }
            }
            Text { text: "›"; color: Theme.discret; font.pixelSize: 22 }
        }
        MouseArea {
            id: zoneCompte
            // Avant que l'état n'arrive (≈ 1 s), le nom d'utilisateur de la session
            readonly property string utilisateur: (reglages.etat.compte && reglages.etat.compte.utilisateur) || Quickshell.env("USER") || ""
            readonly property string nom: (reglages.etat.compte && reglages.etat.compte.nom) || utilisateur
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: reglages.aller("compte", true)
        }
    }
    // Blocs (Connexions, Appareils, Personnalisation, Vie privée et compte,
    // Système) : un titre puis les rubriques, comme Android et macOS.
    Repeater {
        model: reglages.blocs
        delegate: ColumnLayout {
            id: bloc
            required property var modelData
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 8
            Etiquette { texte: bloc.modelData.titre }
            GridLayout {
                Layout.fillWidth: true
                columns: 5
                rowSpacing: 10
                columnSpacing: 10
                Repeater {
                    model: bloc.modelData.rubriques
                    delegate: Rectangle {
                        id: tuile
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: Theme.retro ? 116 : 112
                        radius: Theme.arrondiCarte
                        color: Theme.retro ? Theme.toucheBas : (zoneTuile.containsMouse ? Theme.carteChoisie : Theme.carte)
                        gradient: Theme.retro ? relief : null
                        border.width: 1
                        border.color: Theme.retro ? (zoneTuile.containsMouse ? Theme.accent : Theme.toucheBord) : Theme.trait
                        // Pas de « y » ici : la grille place les tuiles, on décale seulement le dessin.
                        // Atelier : la touche s'enfonce au clic.
                        transform: Translate { y: Theme.retro ? (zoneTuile.pressed ? 3 : 0) : (zoneTuile.containsMouse ? -2 : 0) }
                        Gradient {
                            id: relief
                            GradientStop { position: 0; color: Theme.toucheHaut }
                            GradientStop { position: 1; color: Theme.toucheBas }
                        }
                        Rectangle { visible: Theme.retro && !zoneTuile.pressed; z: -1; anchors.fill: parent; anchors.topMargin: 6; anchors.bottomMargin: -3; radius: parent.radius; color: Theme.toucheOmbre }
                        // Voyant des rubriques qui s'allument et s'éteignent
                        Rectangle {
                            visible: Theme.retro && (tuile.modelData === "wifi" || tuile.modelData === "bluetooth")
                            readonly property bool allume: tuile.modelData === "wifi" ? reglages.wifi.actif === true : reglages.bt.actif === true
                            anchors { right: parent.right; top: parent.top; margins: 12 }
                            width: 8; height: 8; radius: 4
                            color: allume ? Theme.accent : Theme.ledEteinte
                            Rectangle { visible: parent.allume; anchors.centerIn: parent; width: 16; height: 16; radius: 8; color: Theme.accent; opacity: 0.22 }
                        }
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 6
                            Rectangle {
                                implicitWidth: 34
                                implicitHeight: 34
                                radius: Theme.retro ? 8 : 11
                                color: Theme.retro ? Theme.toucheSombre : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                                Icone { anchors.centerIn: parent; trace: reglages.icones[tuile.modelData]; taille: 20; couleur: Theme.retro ? Theme.surSombre : Theme.accentTexte }
                            }
                            Item { Layout.fillHeight: true }
                            Text {
                                Layout.fillWidth: true
                                text: reglages.titres[tuile.modelData]
                                color: Theme.texte
                                font.family: Theme.police
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                lineHeight: 0.95
                            }
                            Text {
                                Layout.fillWidth: true
                                text: reglages.etatRubrique(tuile.modelData)
                                color: Theme.discret
                                font.family: Theme.police
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                        MouseArea {
                            id: zoneTuile
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: reglages.aller(tuile.modelData, true)
                        }
                    }
                }
                // Cases vides : les tuiles gardent la même largeur d'un bloc à l'autre
                Repeater {
                    model: (5 - bloc.modelData.rubriques.length % 5) % 5
                    delegate: Item { Layout.fillWidth: true; Layout.preferredWidth: 1 }
                }
            }
        }
    }
}
