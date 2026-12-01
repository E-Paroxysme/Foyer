// Géré par Foyer. Module disque du hub : espace occupé en bargraphe. Petit : une
// ligne ; normal : le disque principal ; grand : chaque disque (clés USB comprises).
import QtQuick
import QtQuick.Layouts
import Quickshell.Io

CadreModule {
    id: mod
    property int cran: 1
    property bool actif: false
    property var disques: []               // { point, nom, taille, libre }
    readonly property var principal: disques.length ? disques[0] : null

    titre: cran === 0 ? "" : Langue.t("DISQUE")
    detail: principal && cran > 0 ? libre(principal) + Langue.t(" LIBRES") : ""
    marge: cran === 0 ? 10 : 14

    function go(o) {
        return o >= 1e12 ? (o / 1e12).toFixed(1).replace(".", ",") + Langue.t(" To") : Math.round(o / 1e9) + Langue.t(" Go");
    }
    function libre(d) {
        return go(d.libre);
    }
    onActifChanged: if (actif) lecture.running = true
    Component.onCompleted: if (actif) lecture.running = true
    Timer {
        interval: 30000
        repeat: true
        running: mod.actif
        onTriggered: lecture.running = true
    }
    Process {
        id: lecture
        command: ["df", "-B1", "--output=target,size,avail", "-x", "tmpfs", "-x", "devtmpfs", "-x", "efivarfs", "-x", "overlay", "-x", "squashfs"]
        stdout: StdioCollector {
            onStreamFinished: {
                const vus = {};
                const l = text.trim().split("\n").slice(1).map(x => x.trim().split(/\s+/)).filter(x => x.length >= 3)
                    .map(x => ({ point: x[0], taille: Number(x[1]), libre: Number(x[2]) }))
                    .filter(d => d.taille > 2e9 && (d.point === "/" || d.point === "/home" || d.point.startsWith("/run/media/") || d.point.startsWith("/mnt/")))
                    .filter(d => {
                        // Sous-volumes btrfs (/ et /home sur la même partition) : une seule fois
                        const cle = d.taille + ":" + d.libre;
                        if (vus[cle]) return false;
                        vus[cle] = true;
                        return true;
                    })
                    .map(d => Object.assign(d, { nom: d.point === "/" ? Langue.t("SYSTÈME") : (d.point === "/home" ? Langue.t("DOCUMENTS") : d.point.split("/").pop().toUpperCase()) }));
                mod.disques = l;
            }
        }
    }

    Repeater {
        model: mod.cran === 2 ? mod.disques : (mod.principal ? [mod.principal] : [])
        delegate: ColumnLayout {
            required property var modelData
            readonly property real occupe: 1 - modelData.libre / Math.max(1, modelData.taille)
            Layout.fillWidth: true
            spacing: 4
            RowLayout {
                visible: mod.cran !== 1
                Layout.fillWidth: true
                Text {
                    text: mod.cran === 0 ? Langue.t("DISQUE") : modelData.nom
                    color: mod.pale
                    font.family: Theme.policeMono
                    font.pixelSize: 10
                    font.letterSpacing: 1.5
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: mod.libre(modelData) + Langue.t(" libres / ") + mod.go(modelData.taille)
                    color: mod.encre
                    font.family: Theme.policeMono
                    font.pixelSize: 10
                }
            }
            Bargraphe {
                Layout.fillWidth: true
                implicitHeight: mod.cran === 0 ? 8 : 14
                segments: Math.max(10, Math.min(32, Math.floor(mod.width / 14)))
                sombre: Theme.retro ? false : true
                valeur: parent.occupe
            }
            Text {
                visible: mod.cran === 1
                text: Math.round(parent.occupe * 100) + Langue.t(" % occupé · ") + mod.go(modelData.taille)
                color: mod.pale
                font.family: Theme.policeMono
                font.pixelSize: 10
            }
        }
    }
    Text {
        visible: mod.disques.length === 0
        text: "…"
        color: mod.pale
    }
}
