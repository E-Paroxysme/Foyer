// Géré par Foyer. Module mixeur du hub : volume par source de son. Petit : sortie
// et micro ; normal : une ligne par appli qui joue ; grand : lignes plus hautes,
// avec le pourcentage et la touche muet. Molette sur une ligne : ±5 %.
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire

CadreModule {
    id: mod
    property int cran: 1
    property bool actif: false
    signal ouvrirVue

    readonly property var applis: Pipewire.nodes.values.filter(n => n.audio && n.isStream
        && (n.properties || {})["media.class"] === "Stream/Output/Audio"
        && !String((n.properties || {})["application.name"] || "").toLowerCase().includes("cava"))
    readonly property var voies: [
        { noeud: Pipewire.defaultAudioSink, nom: Langue.t("SORTIE") },
        { noeud: Pipewire.defaultAudioSource, nom: Langue.t("MICRO") }
    ].filter(v => v.noeud).concat(cran === 0 ? [] : applis.map(n => ({
        noeud: n,
        nom: String((n.properties || {})["application.name"] || n.description || n.name || Langue.t("APPLI")).toUpperCase()
    })))

    titre: Langue.t("MIXEUR")
    detail: applis.length ? applis.length + (applis.length > 1 ? Langue.t(" APPLIS") : Langue.t(" APPLI")) : ""
    cliquable: true
    onOuvrir: ouvrirVue()

    PwObjectTracker {
        objects: mod.actif ? mod.voies.map(v => v.noeud) : []
    }

    Repeater {
        model: mod.voies
        delegate: RowLayout {
            id: voie
            required property var modelData
            readonly property var audio: modelData.noeud ? modelData.noeud.audio : null
            readonly property real volume: audio ? Math.round(Math.min(1.5, audio.volume) * 100) : 0
            readonly property bool muet: !!(audio && audio.muted)
            function regler(v) {
                if (!audio) return;
                audio.muted = false;
                audio.volume = Math.max(0, Math.min(100, v)) / 100;
            }
            Layout.fillWidth: true
            Layout.preferredHeight: mod.cran === 2 ? 34 : 24
            spacing: 8
            Text {
                Layout.preferredWidth: Math.min(84, mod.width * 0.28)
                text: voie.modelData.nom
                color: voie.muet ? mod.pale : mod.encre
                font.family: Theme.policeMono
                font.pixelSize: 10
                font.letterSpacing: 1
                elide: Text.ElideRight
            }
            Curseur {
                Layout.fillWidth: true
                graduations: false
                valeur: voie.muet ? 0 : voie.volume
                opacity: voie.muet ? 0.45 : 1
                onDeplace: v => voie.regler(v)
                onLache: v => voie.regler(v)
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onWheel: w => voie.regler(voie.volume + (w.angleDelta.y > 0 ? 5 : -5))
                }
            }
            Text {
                visible: mod.cran === 2 || mod.width > 260
                Layout.preferredWidth: 34
                horizontalAlignment: Text.AlignRight
                text: voie.muet ? Langue.t("MUET") : voie.volume + "%"
                color: mod.pale
                font.family: Theme.policeMono
                font.pixelSize: 10
            }
            Touche {
                visible: Theme.retro && mod.cran === 2
                implicitWidth: 34
                implicitHeight: 26
                arrondi: 7
                glyphe: "M"
                tailleIcone: 11
                accent: voie.muet
                onClic: if (voie.audio) voie.audio.muted = !voie.audio.muted
            }
            Bouton {
                visible: !Theme.retro && mod.cran === 2
                glyphe: voie.muet ? "🔇" : "🔈"
                onClic: if (voie.audio) voie.audio.muted = !voie.audio.muted
            }
        }
    }
    Text {
        visible: mod.cran > 0 && mod.applis.length === 0
        text: Theme.retro ? Langue.t("AUCUNE APPLI NE JOUE") : Langue.t("Aucune appli ne joue")
        color: mod.pale
        font.family: Theme.policeEtiquette
        font.pixelSize: 10
        font.letterSpacing: Theme.retro ? 1.5 : 0
    }
}
