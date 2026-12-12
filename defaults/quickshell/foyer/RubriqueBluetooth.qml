// Géré par Foyer. Réglages › Bluetooth. Les données et les actions sont dans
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
    spacing: 8
    Carte {
        Layout.fillWidth: true
        LigneInter {
            titre: Langue.t("Mode avion")
            aide: Langue.t("Coupe le Wi-Fi et le Bluetooth d'un coup")
            actif: reglages.r("avion", false)
            onBascule: v => reglages.basculerAvion(v)
        }
    }
    Etiquette { texte: Langue.t("Mes appareils"); Layout.topMargin: 4 }
    Text {
        visible: reglages.bt.actif && (reglages.bt.appareils || []).filter(a => a.appaire).length === 0
        text: Langue.t("Aucun appareil appairé.")
        color: Theme.discret
        font.family: Theme.police
        font.pixelSize: 14
    }
    Repeater {
        model: reglages.bt.actif ? (reglages.bt.appareils || []).filter(a => a.appaire) : []
        delegate: Appareil {
            modele: modelData
            onAction: act => reglages.actionBt(act, modelData)
        }
    }
    RowLayout {
        visible: reglages.bt.actif
        Layout.topMargin: 8
        Etiquette { texte: Langue.t("À proximité") }
        Item { Layout.fillWidth: true }
        Bouton {
            texte: reglages.btRecherche ? Langue.t("Recherche…") : Langue.t("Rechercher")
            actif: !reglages.btRecherche
            onClic: reglages.lireBt(true)
        }
    }
    Text {
        visible: reglages.bt.actif
        text: reglages.btRecherche ? Langue.t("Mets ton appareil en mode appairage…") : Langue.t("Clique sur Rechercher, puis choisis l'appareil.")
        color: Theme.discret
        font.family: Theme.police
        font.pixelSize: 13
    }
    Repeater {
        model: reglages.bt.actif ? (reglages.bt.appareils || []).filter(a => !a.appaire) : []
        delegate: Appareil {
            modele: modelData
            onAction: act => reglages.actionBt(act, modelData)
        }
    }
}
