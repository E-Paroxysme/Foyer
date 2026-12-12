// Géré par Foyer. Réglages › Notifications. Les données et les actions sont dans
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
            titre: Langue.t("Ne pas déranger")
            aide: Langue.t("Les notifications arrivent dans l'historique sans s'afficher (sauf les urgentes)")
            actif: !!(reglages.pastille && reglages.pastille.nePasDeranger)
            onBascule: v => { if (reglages.pastille) reglages.pastille.nePasDeranger = v; }
        }
        Ligne {
            titre: Langue.t("Historique")
            valeur: reglages.pastille ? (reglages.pastille.nonLues + Langue.t(" non lue") + (reglages.pastille.nonLues > 1 ? "s" : "")) : ""
            bouton: Langue.t("Ouvrir")
            onAction: {
                reglages.fermer();
                Quickshell.execDetached(["qs", "-c", "foyer", "ipc", "call", "pastille", "historique"]);
            }
        }
        Ligne { titre: Langue.t("Durée d'affichage"); valeur: Langue.t("5 secondes") }
        Ligne { titre: Langue.t("Rappels de l'agenda"); valeur: Langue.t("15 minutes avant") }
    }
}
