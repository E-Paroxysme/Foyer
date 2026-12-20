// Géré par Foyer. Réglages › Langue, heure et clavier. Les données et les actions sont dans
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
    spacing: 10
    Carte {
        Layout.fillWidth: true
        LigneSegments {
            titre: Langue.t("Langue de l'interface")
            choix: [{ nom: "Français", valeur: "fr" }, { nom: "English", valeur: "en" }]
            valeur: Langue.code
            onChoisi: v => reglages.agir(["langue", v], () => {}, Langue.t("Changement refusé."))
        }
    }
    Carte {
        Layout.fillWidth: true
        LigneInter {
            titre: Langue.t("Date et heure automatiques")
            aide: Langue.t("Fuseau : ") + (reglages.etat.heure ? reglages.etat.heure.fuseau : "")
            actif: reglages.etat.heure ? reglages.etat.heure.auto : true
            onBascule: v => reglages.agir(["heure", v ? 1 : 0], () => reglages.lireEtat())
        }
    }
    Carte {
        Layout.fillWidth: true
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
}
