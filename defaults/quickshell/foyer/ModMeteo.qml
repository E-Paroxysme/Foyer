// Géré par Foyer. Module météo du hub. Petit : icône et température ;
// normal : aujourd'hui et 4 jours ; grand : en plus, heure par heure.
// Les dessins en gros pixels et les libellés viennent de la vue Météo.
import QtQuick
import QtQuick.Layouts

CadreModule {
    id: mod
    property var donnees: null
    property var dessin: null            // la vue Météo (pixels, libellés)
    property int cran: 1
    readonly property bool pret: !!(donnees && donnees.actuel && dessin)
    readonly property var nomsJours: [Langue.t("DIM"), Langue.t("LUN"), Langue.t("MAR"), Langue.t("MER"), Langue.t("JEU"), Langue.t("VEN"), Langue.t("SAM")]

    titre: cran === 0 ? "" : Langue.t("MÉTÉO")
    detail: pret && donnees.lieu ? donnees.lieu.toUpperCase() : ""
    cliquable: true
    marge: cran === 0 ? 10 : 14
    onOuvrir: mod.ouvrirVue()
    signal ouvrirVue

    component Pixels: Grid {
        id: px
        property var couleurs: []
        property real cote: 30
        columns: 10
        spacing: 0
        Repeater {
            model: px.couleurs
            delegate: Rectangle {
                required property var modelData
                width: px.cote / 10
                height: px.cote / 10
                color: modelData
            }
        }
    }

    // Pas encore de ville : un mot pour la choisir
    Text {
        visible: !mod.pret
        Layout.fillWidth: true
        text: Theme.retro ? Langue.t("CHOISIR UNE VILLE ▸") : Langue.t("Choisir une ville ›")
        elide: Text.ElideRight
        color: Theme.accentTexte
        font.family: Theme.policeEtiquette
        font.pixelSize: 12
        font.letterSpacing: Theme.retro ? 1.5 : 0
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: mod.ouvrirVue()
        }
    }

    // Aujourd'hui
    RowLayout {
        visible: mod.pret
        Layout.fillWidth: true
        spacing: 12
        Pixels {
            cote: mod.cran === 0 ? 30 : 44
            couleurs: mod.pret ? mod.dessin.pixels(mod.donnees.actuel.code) : []
        }
        ColumnLayout {
            spacing: 0
            Layout.fillWidth: true
            Text {
                text: mod.pret ? Math.round(mod.donnees.actuel.temperature) + "°" : ""
                color: mod.encre
                font.family: Theme.policeDonnees
                font.pixelSize: mod.cran === 0 ? 26 : 34
                font.weight: Font.DemiBold
                font.letterSpacing: -1
            }
            Text {
                visible: mod.cran > 0 || mod.width > 200
                Layout.fillWidth: true
                text: mod.pret ? mod.dessin.libelle(mod.donnees.actuel.code) + (mod.cran > 0 && mod.donnees.jours && mod.donnees.jours.length ? " · " + Math.round(mod.donnees.jours[0].max) + "° / " + Math.round(mod.donnees.jours[0].min) + "°" : "") : ""
                color: mod.pale
                font.family: Theme.policeMono
                font.pixelSize: 10
                font.letterSpacing: 1
                elide: Text.ElideRight
            }
        }
    }

    // Les 4 jours suivants
    RowLayout {
        visible: mod.pret && mod.cran > 0
        Layout.fillWidth: true
        spacing: 4
        Repeater {
            model: mod.pret && mod.donnees.jours ? mod.donnees.jours.slice(1, 5) : []
            delegate: ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 3
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: mod.nomsJours[new Date(modelData.date + "T12:00").getDay()]
                    color: mod.pale
                    font.family: Theme.policeMono
                    font.pixelSize: 9
                    font.letterSpacing: 1
                }
                Pixels {
                    Layout.alignment: Qt.AlignHCenter
                    cote: 20
                    couleurs: mod.dessin.pixels(modelData.code)
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Math.round(modelData.max) + "°<font color='" + mod.pale + "'> " + Math.round(modelData.min) + "°</font>"
                    textFormat: Text.StyledText
                    color: mod.encre
                    font.family: Theme.policeMono
                    font.pixelSize: 11
                }
            }
        }
    }

    // Heure par heure (grand)
    Flow {
        visible: mod.pret && mod.cran === 2
        Layout.fillWidth: true
        spacing: 6
        Text {
            visible: mod.pret && !mod.donnees.heures
            text: Langue.t("Heure par heure : à la prochaine mise à jour de la météo.")
            color: mod.pale
            font.family: Theme.policeEtiquette
            font.pixelSize: 10
        }
        Repeater {
            model: mod.pret && mod.donnees.heures ? mod.donnees.heures.slice(0, Math.max(4, Math.floor((mod.width - 28) / 46) * 2)) : []
            delegate: Rectangle {
                required property var modelData
                width: 40
                height: 58
                radius: 8
                color: Theme.fondCreux
                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.heure.slice(0, 2) + "h"
                        color: mod.pale
                        font.family: Theme.policeMono
                        font.pixelSize: 9
                    }
                    Pixels {
                        anchors.horizontalCenter: parent.horizontalCenter
                        cote: 16
                        couleurs: mod.dessin.pixels(modelData.code)
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Math.round(modelData.temperature) + "°"
                        color: mod.encre
                        font.family: Theme.policeMono
                        font.pixelSize: 11
                    }
                }
            }
        }
    }
}
