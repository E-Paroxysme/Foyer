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
        ColumnLayout {
            id: colClavier
            Layout.fillWidth: true
            spacing: 8
            property bool ajout: false
            readonly property var noms: ({ "fr": Langue.t("Français (AZERTY)"), "fr(bepo)": Langue.t("Français (BÉPO)"), "fr(oss)": Langue.t("Français (variante)"), "us": Langue.t("Anglais (QWERTY)"), "us(intl)": Langue.t("Anglais international"), "gb": Langue.t("Anglais (Royaume-Uni)"), "de": Langue.t("Allemand"), "es": Langue.t("Espagnol"), "it": Langue.t("Italien"), "ch(fr)": Langue.t("Suisse romand"), "be": Langue.t("Belge"), "ca(fr)": Langue.t("Canadien français"), "ar": Langue.t("Arabe"), "ru": Langue.t("Russe") })
            readonly property var actives: (reglages.r("entrees.dispositions", [{ code: "fr", variante: "" }])).map(d => d.code + (d.variante ? "(" + d.variante + ")" : ""))
            RowLayout {
                Layout.fillWidth: true
                Text { text: Langue.t("Dispositions du clavier"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
                Text { visible: colClavier.actives.length > 1; text: Langue.t("Alt + Maj pour changer"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12 }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: colClavier.actives
                    delegate: Bouton {
                        required property var modelData
                        required property int index
                        texte: (colClavier.noms[modelData] || modelData) + (colClavier.actives.length > 1 ? "  ×" : "")
                        onClic: if (colClavier.actives.length > 1) reglages.changerClavier(colClavier.actives.filter((x, i) => i !== index))
                    }
                }
                Bouton { texte: Langue.t("+ Ajouter"); onClic: colClavier.ajout = !colClavier.ajout }
            }
            Flow {
                visible: colClavier.ajout
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: Object.keys(colClavier.noms).filter(k => !colClavier.actives.includes(k))
                    delegate: Bouton {
                        required property var modelData
                        texte: colClavier.noms[modelData]
                        onClic: { colClavier.ajout = false; reglages.changerClavier(colClavier.actives.concat([modelData])); }
                    }
                }
            }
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
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 12
                        Text {
                            Layout.fillWidth: true
                            text: Langue.t(modelData.action)
                            color: Theme.texte
                            font.family: Theme.police
                            font.pixelSize: 13
                            wrapMode: Text.Wrap
                        }
                        Rectangle {
                            implicitWidth: touchesTxt.implicitWidth + 14
                            implicitHeight: 24
                            radius: 6
                            color: Theme.voile(0.06)
                            border.width: 1
                            border.color: Theme.trait
                            Text {
                                id: touchesTxt
                                anchors.centerIn: parent
                                text: Langue.t(parent.parent.modelData.touches)
                                color: Theme.texte
                                font.family: Theme.policeMono
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }
    }
}
