// Géré par Foyer. Lecteur de musique du hub : cassette en Atelier, lecteur avec pochette et égaliseur sinon.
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
    Rectangle {
        id: musique
        readonly property var p: hub.lecteur
        readonly property bool avecEgaliseur: hub.egaliseur && mod.cran > 0
        readonly property real hEgaliseur: mod.cran === 2 ? 76 : 44
        readonly property real cotePochette: mod.cran === 2 ? 72 : (mod.cran === 0 ? 40 : 48)
        visible: !Theme.retro && p !== null
        Layout.fillWidth: true
        Layout.preferredHeight: cotePochette + 26 + (avecEgaliseur ? hEgaliseur + 10 : 0)
        radius: Theme.arrondiCarte
        color: Theme.carte
        border.width: 1
        border.color: Theme.trait

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            anchors.rightMargin: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 14
                // Étroit : la pochette, puis « suivant », s'effacent avant le titre
                Rectangle {
                    visible: mod.width >= 300
                    Layout.preferredWidth: musique.cotePochette
                    Layout.preferredHeight: musique.cotePochette
                    radius: 12
                    color: Theme.bouton
                    clip: true
                    Logo {
                        anchors.centerIn: parent
                        visible: pochette.status !== Image.Ready
                        taille: 20
                    }
                    Image {
                        id: pochette
                        anchors.fill: parent
                        source: musique.p ? (musique.p.trackArtUrl || "") : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 96
                        sourceSize.height: 96
                        asynchronous: true
                    }
                }
                ColumnLayout {
                    spacing: 2
                    Layout.fillWidth: true
                    Layout.minimumWidth: 70
                    Text {
                        text: musique.p ? (musique.p.trackTitle || musique.p.identity || Langue.t("Lecture")) : ""
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: musique.p ? [musique.p.trackArtist, musique.p.identity].filter(s => s).join(" — ") : ""
                        color: Theme.discret
                        font.family: Theme.police
                        font.pixelSize: 13
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
                Bouton {
                    visible: mod.width >= 400
                    glyphe: "⏮"
                    actif: !!(musique.p && musique.p.canGoPrevious)
                    onClic: musique.p.previous()
                }
                Bouton {
                    glyphe: musique.p && musique.p.isPlaying ? "⏸" : "▶"
                    rond: true
                    plein: true
                    actif: !!(musique.p && musique.p.canTogglePlaying)
                    onClic: musique.p.togglePlaying()
                }
                Bouton {
                    visible: mod.width >= 230
                    glyphe: "⏭"
                    actif: !!(musique.p && musique.p.canGoNext)
                    onClic: musique.p.next()
                }
            }

            // Égaliseur en colonnes (cava) ; à plat si rien ne joue
            Row {
                visible: musique.avecEgaliseur
                Layout.fillWidth: true
                Layout.preferredHeight: musique.hEgaliseur
                spacing: 4
                Repeater {
                    model: hub.nbBarres
                    delegate: Item {
                        id: colonne
                        required property int index
                        readonly property real niveau: hub.barres.length > index ? hub.barres[index] : 0
                        width: (parent.width - (hub.nbBarres - 1) * 4) / hub.nbBarres
                        height: musique.hEgaliseur
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: Math.max(3, colonne.niveau * parent.height)
                            radius: 2
                            gradient: Gradient {
                                GradientStop { position: 0; color: Theme.accentClair }
                                GradientStop { position: 0.45; color: Theme.accent }
                                GradientStop { position: 1; color: Theme.accentFonce }
                            }
                            Behavior on height {
                                enabled: !Theme.eco
                                NumberAnimation { duration: 70 }
                            }
                        }
                    }
                }
            }
        }
    }

    // Lecteur cassette (thème Atelier)
    Cassette {
        visible: Theme.retro && hub.lecteur !== null
        cran: mod.cran
        Layout.fillWidth: true
        lecteur: hub.lecteur
        actif: hub.ouvert && hub.vue === "accueil"
    }
}
