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
    // Par application : chaque appli qui a déjà envoyé une notification
    property var applis: []
    FileView {
        path: Quickshell.env("HOME") + "/.local/state/foyer/notif-applis.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const v = JSON.parse(text());
                applis = Object.keys(v).sort((x, y) => (v[y].vu || 0) - (v[x].vu || 0));
            } catch (e) {
                applis = [];
            }
        }
    }
    Etiquette { texte: Langue.t("Par application"); Layout.topMargin: 6 }
    Carte {
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            text: applis.length === 0 ? Langue.t("Les applis apparaissent ici dès leur première notification.")
                                      : Langue.t("Discrètes : dans l'historique, sans s'afficher ni sonner. Bloquées : jetées.")
            wrapMode: Text.WordWrap
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 12
        }
        Repeater {
            model: applis
            delegate: LigneSegments {
                required property string modelData
                titre: modelData
                choix: [{ nom: Langue.t("Normales"), valeur: "normales" }, { nom: Langue.t("Discrètes"), valeur: "discretes" }, { nom: Langue.t("Bloquées"), valeur: "bloquees" }]
                valeur: (reglages.r("notifications.applis", {}) || {})[modelData] || "normales"
                onChoisi: v => reglages.agir(["notifications", "appli=" + modelData + "=" + v], () => reglages.lireEtat())
            }
        }
    }
}
