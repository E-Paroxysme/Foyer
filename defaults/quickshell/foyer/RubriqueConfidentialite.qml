// Géré par Foyer. Réglages › Confidentialité. Les données et les actions sont dans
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
        LigneInter {
            titre: Langue.t("Se souvenir des fichiers récents")
            aide: Langue.t("Liste des derniers fichiers ouverts dans les applications")
            actif: reglages.etat.confidentialite ? reglages.etat.confidentialite.recents : true
            onBascule: v => reglages.agir(["confidentialite", "recents=" + (v ? 1 : 0)], () => reglages.lireEtat())
        }
        LigneInter {
            titre: Langue.t("Vider la corbeille automatiquement")
            aide: Langue.t("Les fichiers de plus de 30 jours sont supprimés")
            actif: reglages.etat.confidentialite ? reglages.etat.confidentialite.corbeille : false
            onBascule: v => reglages.agir(["confidentialite", "corbeille=" + (v ? 1 : 0)], () => reglages.lireEtat())
        }
        Ligne {
            titre: Langue.t("Historique du presse-papier")
            valeur: Langue.t("Vidé à chaque ouverture de session")
            bouton: Langue.t("Vider maintenant")
            onAction: reglages.agir(["confidentialite", "presse-papier=1"])
        }
        Ligne {
            titre: Langue.t("Micro, caméra, partage d'écran")
            valeur: Langue.t("Signalés par la pastille dès qu'ils servent")
        }
    }
    // Réseau de confiance : les appareils du réseau local peuvent joindre ce PC
    Carte {
        id: carteConfiance
        Layout.fillWidth: true
        readonly property var conf: reglages.etat.confidentialite ? (reglages.etat.confidentialite.confiance || {}) : ({})
        visible: conf.disponible === true
        LigneInter {
            titre: carteConfiance.conf.reseau ? Langue.t("Réseau de confiance : %1").arg(carteConfiance.conf.reseau) : Langue.t("Réseau de confiance")
            aide: Langue.t("Les appareils de ce réseau peuvent joindre ce PC : enceintes Sonos, Chromecast, télés DLNA. À activer chez toi seulement, pas sur un réseau public ou d'établissement.")
            enabled: !!carteConfiance.conf.reseau
            actif: carteConfiance.conf.actif === true
            onBascule: v => reglages.agir(["confidentialite", "confiance=" + (v ? 1 : 0)], () => reglages.lireEtat(), Langue.t("Changement refusé."))
        }
    }
    // DNS : qui voit les sites que tu visites
    Carte {
        Layout.fillWidth: true
        Etiquette { texte: Langue.t("Noms des sites (DNS)") }
        Text {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 12
            text: Langue.t("Souple : chiffré vers Quad9 quand le réseau le permet, sinon en clair, Internet ne coupe jamais. Strict : toujours chiffré, mais plus rien ne marche si le réseau le bloque. Réseau : celui de la box ou du Wi-Fi, utile pour les Wi-Fi d'hôtel ou de gare à page de connexion.")
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            readonly property string mode: reglages.etat.confidentialite ? (reglages.etat.confidentialite.dns || "souple") : "souple"
            Repeater {
                model: [["souple", Langue.t("Souple")], ["strict", Langue.t("Strict")], ["reseau", Langue.t("Réseau")]]
                delegate: Bouton {
                    required property var modelData
                    Layout.fillWidth: true
                    texte: modelData[1]
                    plein: parent.mode === modelData[0]
                    onClic: reglages.agir(["confidentialite", "dns=" + modelData[0]], () => reglages.lireEtat(), Langue.t("Changement refusé."))
                }
            }
        }
    }
}
