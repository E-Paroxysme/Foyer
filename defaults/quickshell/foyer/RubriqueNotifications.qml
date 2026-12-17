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
        // Durée d'une notification ordinaire (une appli peut en demander une
        // autre ; les urgentes restent 20 s ; la souris dessus fige le temps)
        LigneSegments {
            titre: Langue.t("Durée d'affichage")
            choix: [{ nom: "5 s", valeur: 5 }, { nom: "8 s", valeur: 8 }, { nom: "12 s", valeur: 12 }]
            valeur: reglages.r("notifications.duree", 5)
            onChoisi: v => reglages.agir(["notifications", "duree=" + v], () => reglages.lireEtat())
        }
        LigneSegments {
            titre: Langue.t("Rappels de l'agenda")
            choix: [{ nom: Langue.t("Aucun"), valeur: 0 }, { nom: "5 min", valeur: 5 }, { nom: "15 min", valeur: 15 }, { nom: "30 min", valeur: 30 }]
            valeur: reglages.r("notifications.rappel", 15)
            onChoisi: v => reglages.agir(["notifications", "rappel=" + v], () => reglages.lireEtat())
        }
    }
}
