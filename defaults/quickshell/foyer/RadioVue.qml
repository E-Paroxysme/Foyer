// Géré par Foyer. La radio dans le hub (thème Atelier) : cadran à aiguille,
// haut-parleur, touches de stations. L'écoute continue hub fermé.
import QtQuick
import QtQuick.Layouts
import Quickshell

Item {
    id: vue
    property bool actif: false
    signal fermer
    implicitHeight: colonne.implicitHeight

    function ouvrir() {
        forceActiveFocus();
    }
    Keys.onEscapePressed: vue.fermer()
    Keys.onSpacePressed: Radio.basculer()
    Keys.onLeftPressed: Radio.ecouter(Math.max(0, Radio.choix - 1))
    Keys.onRightPressed: Radio.ecouter(Math.min(Radio.stations.length - 1, Radio.choix + 1))

    ColumnLayout {
        id: colonne
        width: parent.width
        spacing: 14

        EnteteVue {
            Layout.fillWidth: true
            titre: Langue.t("RADIO")
            detail: Radio.enEcoute ? Langue.t("● EN DIRECT") : Langue.t("ARRÊT")
            couleurDetail: Radio.enEcoute ? Theme.alerte : Theme.etiquette
            onRetour: vue.fermer()
        }

        // Cadran
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 96
            radius: 10
            border.width: 1
            border.color: Qt.darker(Theme.cadranBas, 1.12)
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.cadran }
                GradientStop { position: 1; color: Theme.cadranBas }
            }
            clip: true
            Row {
                x: 18
                y: 12
                width: parent.width - 36
                spacing: (width - 41 * 1) / 40
                Repeater {
                    model: 41
                    delegate: Rectangle {
                        required property int index
                        width: 1
                        height: index % 5 === 0 ? 14 : 7
                        color: Theme.etiquetteCadran
                    }
                }
            }
            Repeater {
                model: Radio.stations
                delegate: Text {
                    required property var modelData
                    required property int index
                    x: 18 + (parent.width - 36) * (Radio.stations.length > 1 ? index / (Radio.stations.length - 1) : 0.5) - width / 2
                    y: 34
                    text: modelData.court || modelData.nom
                    color: index === Radio.choix ? Theme.encre : Theme.paleCadran
                    font.family: Theme.policeMono
                    font.pixelSize: 11
                    font.weight: index === Radio.choix ? Font.DemiBold : Font.Normal
                }
            }
            Text {
                x: 18
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 8
                width: parent.width - 36
                text: Radio.erreur || (Radio.enEcoute ? (Radio.station ? Radio.station.nom.toUpperCase() : "") + (Radio.titre ? " · " + Radio.titre.toUpperCase() : "") : Langue.t("EN PAUSE"))
                color: Theme.encreAfficheur
                font.family: Theme.policeAfficheur
                font.pixelSize: 22
                elide: Text.ElideRight
            }
            Rectangle {
                x: 18 + (parent.width - 36) * (Radio.stations.length > 1 ? Radio.choix / (Radio.stations.length - 1) : 0.5) - 1
                y: 6
                width: 2
                height: parent.height - 12
                color: Theme.alerte
                Behavior on x {
                    enabled: Theme.animations
                    SpringAnimation { spring: 2; damping: 0.3 }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            // Haut-parleur
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 210
                radius: 12
                color: Theme.toucheSombre
                clip: true
                Grid {
                    anchors.centerIn: parent
                    columns: Math.max(1, Math.floor((parent.width - 16) / 11))
                    rows: Math.max(0, Math.floor((parent.height - 16) / 11))
                    spacing: 7
                    Repeater {
                        model: Math.max(0, parent.columns * parent.rows)
                        delegate: Rectangle {
                            width: 4
                            height: 4
                            radius: 2
                            color: Theme.ledEteinteSombre
                        }
                    }
                }
            }
            ColumnLayout {
                Layout.preferredWidth: 190
                Layout.maximumWidth: 190
                spacing: 8
                Repeater {
                    model: Radio.stations
                    delegate: Touche {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        Layout.maximumWidth: 190
                        implicitHeight: 32
                        arrondi: 8
                        texte: (modelData.nom || "").toUpperCase()
                        tailleTexte: 10
                        led: true
                        allumee: Radio.enEcoute && Radio.choix === index
                        sombre: Radio.choix === index
                        onClic: Radio.ecouter(index)
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Touche {
                Layout.fillWidth: true
                implicitHeight: 44
                texte: Radio.enEcoute ? Langue.t("❚❚  PAUSE") : Langue.t("▶  ÉCOUTER")
                accent: Radio.enEcoute
                enfoncee: Radio.enEcoute
                onClic: Radio.basculer()
            }
            Touche {
                implicitHeight: 44
                texte: Langue.t("+ STATION")
                onClic: Quickshell.execDetached(["xdg-open", Radio.fichier])
            }
        }
    }
}
