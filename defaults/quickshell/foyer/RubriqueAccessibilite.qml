// Géré par Foyer. Réglages › Accessibilité. Les données et les actions sont dans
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
        LigneSegments {
            titre: Langue.t("Taille du texte des applications")
            choix: [{ nom: Langue.t("Petit"), valeur: 10 }, { nom: Langue.t("Normal"), valeur: 11 }, { nom: Langue.t("Grand"), valeur: 13 }, { nom: Langue.t("Très grand"), valeur: 15 }]
            valeur: Theme.v("police.taille", 11)
            onChoisi: v => reglages.changerTheme(["police.taille=" + v])
        }
        LigneSegments {
            titre: Langue.t("Taille de tout l'affichage")
            choix: [{ nom: Langue.t("Auto"), valeur: "auto" }, { nom: "100 %", valeur: 1 }, { nom: "125 %", valeur: 1.25 }, { nom: "150 %", valeur: 1.5 }, { nom: "200 %", valeur: 2 }]
            valeur: reglages.r("ecran.echelle", "auto")
            onChoisi: v => reglages.agir(["entrees", "echelle=" + v], () => reglages.lireEtat())
        }
        LigneInter {
            titre: Langue.t("Réduire les animations")
            aide: Langue.t("Tout apparaît sans mouvement")
            actif: !Theme.animations
            onBascule: v => reglages.changerTheme(["animations.actives=" + !v])
        }
        LigneInter {
            titre: Langue.t("Panneaux opaques")
            aide: Langue.t("Plus de contraste : le fond ne transparaît plus")
            actif: Theme.v("transparence.panneau", 0.86) >= 0.99
            onBascule: v => reglages.changerTheme(["transparence.panneau=" + (v ? "1" : "null")])
        }
    }
}
