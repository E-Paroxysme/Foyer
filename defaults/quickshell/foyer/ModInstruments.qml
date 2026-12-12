// Géré par Foyer. Instruments du hub : vumètres processeur / carte graphique, mémoire.
// Contenu du module ; le cadre (ModuleHub : taille, glisser-déposer) reste dans Hub.qml.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "Disposition.js" as Disposition

ColumnLayout {
    id: contenuMod
    required property var hub
    required property var mod          // le ModuleHub qui le contient (cran, largeur, style…)
    Layout.fillWidth: true
    spacing: 0
    RowLayout {
        visible: !hub.enRecherche
        Layout.fillWidth: true
        spacing: 12
        Repeater {
            // Modèle fixe : une liste recalculée à chaque mesure recréait les deux
            // vumètres chaque seconde, et l'aiguille sautait sans glisser.
            model: ["cpu", "gpu"]
            delegate: Rectangle {
                required property var modelData
                readonly property bool cpu: modelData === "cpu"
                readonly property var temperature: cpu ? hub.sondes.temp : hub.sondes.tempGpu
                readonly property var mesure: ({ nom: cpu ? "CPU" : "GPU", valeur: cpu ? hub.sondes.cpu : hub.sondes.gpu,
                    detail: temperature !== null && temperature !== undefined ? temperature + " °C" : "" })
                Layout.fillWidth: true
                implicitHeight: vuInstr.implicitHeight + 20
                radius: Theme.arrondiModule
                color: Theme.fondModule
                border.width: 1
                border.color: Theme.bordModule
                Vumetre {
                    id: vuInstr
                    x: 10
                    y: 10
                    width: parent.width - 20
                    nom: parent.mesure.nom
                    valeur: parent.mesure.valeur
                    detail: mod.cran === 0 && mod.width < 420 ? "" : parent.mesure.detail
                    hauteurCadran: [64, 104, Math.max(104, Math.min(150, width * 0.6))][mod.cran]
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        hub.ouvert = false;
                        hub.executer(["qs", "-c", "foyer", "ipc", "call", "systeme", "tachesDepuisHub"]);
                    }
                }
            }
        }
        Rectangle {
            visible: mod.width >= 420
            Layout.preferredWidth: mod.cran === 0 ? 112 : 132
            Layout.fillHeight: true
            radius: Theme.arrondiModule
            color: Theme.fondModule
            border.width: 1
            border.color: Theme.bordModule
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8
                Text {
                    text: Langue.t("MÉMOIRE")
                    color: Theme.paleModule
                    font.family: Theme.policeMono
                    font.pixelSize: 10
                    font.letterSpacing: 2
                }
                Bargraphe {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    vertical: true
                    sombre: false
                    segments: 10
                    seuilRouge: 0.8
                    valeur: hub.sondes.mem / 100
                }
                Text {
                    text: (hub.sondes.memUtilisee / 1073741824).toFixed(1).replace(".", ",") + " / " + Math.round(hub.sondes.memTotale / 1073741824) + Langue.t(" Go")
                    color: Theme.encreModule
                    font.family: Theme.policeMono
                    font.pixelSize: mod.cran === 0 ? 10 : 11
                    font.weight: Font.DemiBold
                }
            }
        }
    }
}
