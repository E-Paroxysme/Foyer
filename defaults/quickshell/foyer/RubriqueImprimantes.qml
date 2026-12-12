// Géré par Foyer. Réglages › Imprimantes et scanners. Les données et les actions sont dans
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
    id: colImp
    spacing: 12
    readonly property var d: reglages.impression || { imprimantes: [], defaut: "", travaux: [], scanners: [], service: true }
    Carte {
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            Etiquette { texte: Langue.t("Imprimantes"); Layout.fillWidth: true }
            Bouton { texte: Langue.t("Actualiser"); onClic: reglages.lireImpression() }
            Bouton { texte: Langue.t("+ Ajouter une imprimante"); plein: true; onClic: { Quickshell.execDetached(["uwsm", "app", "--", "system-config-printer"]); reglages.fermer(); } }
        }
        Text {
            visible: !reglages.impression
            text: Langue.t("Recherche des imprimantes…")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
        }
        Text {
            visible: !!reglages.impression && !colImp.d.service
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: Langue.t("Le service d'impression (CUPS) n'est pas démarré. « foyer update » l'installe et le lance.")
            color: Theme.accentTexte; font.family: Theme.police; font.pixelSize: 12
        }
        Text {
            visible: !!reglages.impression && colImp.d.service && colImp.d.imprimantes.length === 0
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: Langue.t("Aucune imprimante. Les imprimantes réseau récentes (Wi-Fi, « AirPrint ») apparaissent seules ; sinon, « Ajouter une imprimante ».")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
        }
        Repeater {
            model: colImp.d.imprimantes
            delegate: RowLayout {
                id: imp
                required property var modelData
                readonly property bool parDefaut: modelData.nom === reglages.impression.defaut
                Layout.fillWidth: true
                spacing: 10
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text { text: imp.modelData.nom.replace(/_/g, " "); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
                    Text { text: (imp.parDefaut ? Langue.t("Par défaut · ") : "") + (imp.modelData.etat || "—"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12 }
                }
                Bouton { visible: !imp.parDefaut; texte: Langue.t("Par défaut"); onClic: reglages.agir(["imprimante", "defaut", imp.modelData.nom], () => reglages.lireImpression()) }
                Bouton { texte: Langue.t("Page de test"); onClic: reglages.agir(["imprimante", "test", imp.modelData.nom], () => reglages.message = Langue.t("Page de test envoyée."), Langue.t("Page de test impossible.")) }
            }
        }
    }
    Carte {
        Layout.fillWidth: true
        visible: !!reglages.impression && reglages.impression.travaux.length > 0
        Etiquette { texte: Langue.t("En cours d'impression") }
        Repeater {
            model: reglages.impression ? reglages.impression.travaux : []
            delegate: Ligne {
                required property var modelData
                titre: modelData.id
                valeur: modelData.proprietaire
                bouton: Langue.t("Annuler")
                onAction: reglages.agir(["imprimante", "annuler", modelData.id], () => reglages.lireImpression())
            }
        }
    }
    Carte {
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            Etiquette { texte: Langue.t("Scanners"); Layout.fillWidth: true }
            Bouton { texte: Langue.t("Numériser"); plein: true; onClic: { Quickshell.execDetached(["uwsm", "app", "--", "simple-scan"]); reglages.fermer(); } }
        }
        Text {
            visible: !!reglages.impression && reglages.impression.scanners.length === 0
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: Langue.t("Aucun scanner détecté. Branche-le en USB ou allume-le sur le même réseau, puis « Actualiser ».")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
        }
        Repeater {
            model: reglages.impression ? reglages.impression.scanners : []
            delegate: Ligne {
                required property var modelData
                titre: modelData.nom
                valeur: modelData.id.split(":")[0]
            }
        }
    }
}
