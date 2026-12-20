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
}
