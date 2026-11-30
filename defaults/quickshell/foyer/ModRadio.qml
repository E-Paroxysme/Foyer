// Géré par Foyer. Module radio du hub. Petit : la station et lecture ;
// normal : afficheur et touches des stations ; grand : toutes les stations en liste.
import QtQuick
import QtQuick.Layouts

CadreModule {
    id: mod
    property int cran: 1
    signal ouvrirVue

    titre: cran === 0 ? "" : "RADIO"
    detail: Radio.enEcoute ? "● EN DIRECT" : ""
    marge: cran === 0 ? 10 : 14
    cliquable: true
    onOuvrir: ouvrirVue()

    // Afficheur et commandes
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: mod.cran === 0 ? 34 : 42
            radius: 8
            color: Theme.retro ? Theme.afficheur : Theme.carteChoisie
            Column {
                anchors.verticalCenter: parent.verticalCenter
                x: 10
                width: parent.width - 20
                spacing: 0
                Text {
                    width: parent.width
                    text: Radio.station ? (Theme.retro ? Radio.station.nom.toUpperCase() : Radio.station.nom) : "—"
                    color: Theme.retro ? Theme.encreAfficheur : Theme.texte
                    font.family: Theme.retro ? Theme.policeAfficheur : Theme.police
                    font.pixelSize: Theme.retro ? 22 : 14
                    font.weight: Theme.retro ? Font.Normal : Font.DemiBold
                    elide: Text.ElideRight
                }
                Text {
                    visible: mod.cran > 0 && (Radio.titre !== "" || Radio.erreur !== "")
                    width: parent.width
                    text: Radio.erreur || Radio.titre
                    color: Theme.retro ? Theme.encreAfficheur : Theme.discret
                    opacity: 0.8
                    font.family: Theme.policeMono
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
            }
        }
        Touche {
            visible: Theme.retro
            implicitWidth: mod.cran === 0 ? 34 : 42
            implicitHeight: mod.cran === 0 ? 34 : 42
            arrondi: 9
            accent: Radio.enEcoute
            glyphe: Radio.enEcoute ? "■" : "▶"
            tailleIcone: 14
            onClic: Radio.basculer()
        }
        Bouton {
            visible: !Theme.retro
            glyphe: Radio.enEcoute ? "■" : "▶"
            rond: true
            plein: true
            onClic: Radio.basculer()
        }
    }

    // Normal : les stations en touches (autant que la largeur permet)
    RowLayout {
        visible: mod.cran === 1
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: Radio.stations.slice(0, Math.max(2, Math.floor((mod.width - 28) / 70)))
            delegate: Touche {
                required property var modelData
                required property int index
                visible: Theme.retro
                Layout.fillWidth: true
                implicitHeight: 30
                arrondi: 8
                texte: modelData.court || modelData.nom
                tailleTexte: 9
                led: true
                allumee: Radio.enEcoute && Radio.choix === index
                onClic: Radio.ecouter(index)
            }
        }
        Repeater {
            model: Theme.retro ? [] : Radio.stations.slice(0, Math.max(2, Math.floor((mod.width - 28) / 80)))
            delegate: Bouton {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                texte: modelData.court || modelData.nom
                plein: Radio.enEcoute && Radio.choix === index
                onClic: Radio.ecouter(index)
            }
        }
    }

    // Grand : toutes les stations
    Repeater {
        model: mod.cran === 2 ? Radio.stations : []
        delegate: Rectangle {
            required property var modelData
            required property int index
            readonly property bool joue: Radio.enEcoute && Radio.choix === index
            Layout.fillWidth: true
            Layout.preferredHeight: 30
            radius: 8
            color: joue ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) : (zoneSt.containsMouse ? (Theme.retro ? Theme.creux : Theme.carteChoisie) : "transparent")
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 8
                Rectangle {
                    Layout.preferredWidth: 6
                    Layout.preferredHeight: 6
                    radius: 3
                    color: parent.parent.joue ? Theme.accent : (Theme.retro ? Theme.ledEteinte : Theme.trait)
                }
                Text {
                    Layout.fillWidth: true
                    text: modelData.nom
                    color: mod.encre
                    font.family: Theme.police
                    font.pixelSize: 13
                    elide: Text.ElideRight
                }
            }
            MouseArea {
                id: zoneSt
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: parent.joue ? Radio.arreter() : Radio.ecouter(index)
            }
        }
    }
}
