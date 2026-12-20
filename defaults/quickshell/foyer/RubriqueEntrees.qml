// Géré par Foyer. Réglages › Souris et clavier. Les données et les actions sont dans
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
    id: rubEntrees
    required property var reglages
    spacing: 12
    Carte {
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            Text { text: Langue.t("Vitesse du pointeur"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
            Text {
                readonly property real s: reglages.r("entrees.sensibilite", 0)
                text: s === 0 ? "normale" : (s < 0 ? Langue.t("plus lente") : Langue.t("plus rapide"))
                color: Theme.discret; font.family: Theme.police; font.pixelSize: 13
            }
        }
        Curseur {
            Layout.fillWidth: true
            de: -1; a: 1; pas: 0.1
            valeur: reglages.r("entrees.sensibilite", 0)
            onLache: v => reglages.changerEntree("sensibilite", Math.round(v * 10) / 10)
        }
        LigneInter {
            titre: Langue.t("Défilement naturel")
            aide: Langue.t("Le contenu suit les doigts, comme sur un téléphone")
            actif: reglages.r("entrees.defilementNaturel", true)
            onBascule: v => reglages.changerEntree("defilementNaturel", v)
        }
        LigneInter {
            titre: Langue.t("Toucher pour cliquer")
            aide: Langue.t("Une tape sur le pavé tactile vaut un clic")
            actif: reglages.r("entrees.tapClic", true)
            onBascule: v => reglages.changerEntree("tapClic", v)
        }
    }
    Carte {
        Layout.fillWidth: true
        LigneSegments {
            titre: Langue.t("Répétition des touches")
            choix: [{ nom: Langue.t("Lente"), valeur: 25 }, { nom: Langue.t("Normale"), valeur: 35 }, { nom: Langue.t("Rapide"), valeur: 50 }]
            valeur: reglages.r("entrees.vitesseRepetition", 35)
            onChoisi: v => reglages.changerEntree("vitesseRepetition", v)
        }
    }
    // Tous les raccourcis (defaults/foyer/raccourcis.json, vérifié contre raccourcis.lua)
    Repeater {
        model: reglages.raccourcis
        delegate: ColumnLayout {
            required property var modelData
            Layout.fillWidth: true
            spacing: 6
            Etiquette { texte: Langue.t(modelData.nom); Layout.topMargin: 6 }
            Carte {
                Layout.fillWidth: true
                Repeater {
                    model: parent.parent.parent.modelData.raccourcis
                    // Un raccourci : clic pour le changer (sauf Super seul, la dictée,
                    // la souris et les groupes « flèches », « 1 … 0 », « B / F »)
                    delegate: ColumnLayout {
                        id: ligneR
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 6
                        property bool edition: false
                        readonly property string bind: modelData.bind || ""
                        readonly property bool modifiable: bind !== "" && ["SUPER + SUPER_L", "CTRL + SPACE"].indexOf(bind) < 0
                                                           && bind.indexOf("mouse") < 0 && !/[\/…]|flèches/.test(modelData.touches)
                        readonly property string actuelle: (reglages.raccourcisPerso || {})[bind] || bind
                        readonly property bool change: actuelle !== bind
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            Text {
                                Layout.fillWidth: true
                                text: Langue.t(ligneR.modelData.action)
                                color: Theme.texte
                                font.family: Theme.police
                                font.pixelSize: 13
                                wrapMode: Text.Wrap
                            }
                            Rectangle {
                                implicitWidth: touchesTxt.implicitWidth + 14
                                implicitHeight: 24
                                radius: 6
                                color: zoneR.containsMouse && ligneR.modifiable ? Theme.carteChoisie : Theme.voile(0.06)
                                border.width: 1
                                border.color: ligneR.change ? Theme.accent : Theme.trait
                                Text {
                                    id: touchesTxt
                                    anchors.centerIn: parent
                                    text: ligneR.change ? reglages.touchesLisibles(ligneR.actuelle) : Langue.t(ligneR.modelData.touches)
                                    color: ligneR.change ? Theme.accentTexte : Theme.texte
                                    font.family: Theme.policeMono
                                    font.pixelSize: 12
                                }
                                MouseArea {
                                    id: zoneR
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: ligneR.modifiable
                                    cursorShape: ligneR.modifiable ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: ligneR.edition = !ligneR.edition
                                }
                                InfoBulle {
                                    visible: zoneR.containsMouse && ligneR.modifiable && !ligneR.edition
                                    text: Langue.t("Changer ce raccourci")
                                }
                            }
                        }
                        Loader {
                            Layout.fillWidth: true
                            active: ligneR.edition
                            visible: active
                            sourceComponent: EditeurRaccourci {
                                reglages: rubEntrees.reglages
                                origine: ligneR.bind
                                actuelle: ligneR.actuelle
                                onFini: ligneR.edition = false
                            }
                        }
                    }
                }
            }
        }
    }
}
