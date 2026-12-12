// Géré par Foyer. Réglages › Son. Les données et les actions sont dans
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

GridLayout {
    required property var reglages
    id: grilleSon
    columns: 2
    columnSpacing: 14
    rowSpacing: 14
    readonly property var sorties: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && (n.properties || {})["media.class"] === "Audio/Sink")
    readonly property var entrees: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && (n.properties || {})["media.class"] === "Audio/Source")
    readonly property var applis: Pipewire.nodes.values.filter(n => n.audio && n.isStream && (n.properties || {})["media.class"] === "Stream/Output/Audio" && !String((n.properties || {})["application.name"] || "").toLowerCase().includes("cava"))
    Carte {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.alignment: Qt.AlignTop
        Etiquette { texte: Langue.t("Sortie") }
        Repeater {
            model: grilleSon.sorties
            delegate: ChoixRadio {
                required property var modelData
                texte: modelData.description || modelData.nickname || modelData.name
                pris: Pipewire.defaultAudioSink === modelData
                onClic: Pipewire.preferredDefaultAudioSink = modelData
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 6
            Text { text: Langue.t("Volume"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 13; Layout.fillWidth: true }
            Text {
                text: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio ? Math.round(Pipewire.defaultAudioSink.audio.volume * 100) + " %" : "—"
                color: Theme.discret; font.family: Theme.police; font.pixelSize: 13
            }
        }
        Curseur {
            Layout.fillWidth: true
            de: 0; a: 100
            valeur: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio ? Pipewire.defaultAudioSink.audio.volume * 100 : 0
            onDeplace: v => { if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio) Pipewire.defaultAudioSink.audio.volume = v / 100; }
        }
        RowLayout {
            Layout.fillWidth: true
            Text { text: Langue.t("Couper le son"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 13; Layout.fillWidth: true }
            Interrupteur {
                actif: !!(Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio && Pipewire.defaultAudioSink.audio.muted)
                onBascule: v => { if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio) Pipewire.defaultAudioSink.audio.muted = v; }
            }
        }
    }
    Carte {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.alignment: Qt.AlignTop
        Etiquette { texte: Langue.t("Entrée") }
        Repeater {
            model: grilleSon.entrees
            delegate: ChoixRadio {
                required property var modelData
                texte: modelData.description || modelData.nickname || modelData.name
                pris: Pipewire.defaultAudioSource === modelData
                onClic: Pipewire.preferredDefaultAudioSource = modelData
            }
        }
        Etiquette { texte: Langue.t("Par application"); Layout.topMargin: 8 }
        Text {
            visible: grilleSon.applis.length === 0
            text: Langue.t("Aucune application ne joue de son.")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
        }
        Repeater {
            model: grilleSon.applis
            delegate: ColumnLayout {
                id: fluxAppli
                required property var modelData
                Layout.fillWidth: true
                spacing: 4
                Text {
                    text: (modelData.properties || {})["application.name"] || modelData.description || modelData.name
                    color: Theme.texte; font.family: Theme.police; font.pixelSize: 13
                }
                Curseur {
                    Layout.fillWidth: true
                    valeur: fluxAppli.modelData.audio ? fluxAppli.modelData.audio.volume * 100 : 0
                    onDeplace: v => { if (fluxAppli.modelData.audio) fluxAppli.modelData.audio.volume = v / 100; }
                }
            }
        }
    }
    // Petits sons d'interface (touches, ouverture du hub, notifications)
    Carte {
        Layout.fillWidth: true
        Layout.columnSpan: 2
        LigneInter {
            titre: Langue.t("Sons du système")
            aide: Langue.t("Petit clic des touches, ouverture du hub, notifications, capture d'écran")
            actif: Sons.actifs
            onBascule: v => reglages.agir(["sons", v ? "oui" : "non"], () => { if (v) Sons.essayer("notification"); })
        }
        RowLayout {
            visible: Sons.actifs
            Layout.fillWidth: true
            spacing: 12
            Text { text: Langue.t("Volume des sons"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 13 }
            Curseur {
                Layout.fillWidth: true
                de: 0; a: 100
                valeur: Sons.volume * 100
                onLache: v => reglages.agir(["sons", "oui", (v / 100).toFixed(2)], () => Sons.essayer("touche"))
            }
        }
    }
}
