// Géré par Foyer. Les bibelots posés sur le bureau : une petite fenêtre chacun,
// sous les autres fenêtres et au-dessus du fond. Clic droit : ranger le bureau
// (chapitres : le tableau des séries).
import QtQuick
import QtQml
import Quickshell
import Quickshell.Wayland

Instantiator {
    model: Bureau.places
    delegate: PanelWindow {
        id: fen
        required property var modelData
        readonly property var g: Bureau.grille
        screen: Bureau.ecran
        visible: !Bureau.ranger && Bureau.ecran !== null
        anchors {
            top: true
            left: true
        }
        margins {
            left: fen.g.x + fen.modelData.x * fen.g.pas
            top: fen.g.y + fen.modelData.y * fen.g.pas
        }
        implicitWidth: Math.ceil(vue.width)
        implicitHeight: Math.ceil(vue.height)
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        aboveWindows: false
        WlrLayershell.namespace: "foyer-bibelot"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: vue.def && vue.def.clavier ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        VueBibelot {
            id: vue
            cle: fen.modelData.id
            l: fen.modelData.l
            h: fen.modelData.h
            onClicDroit: {
                if (cle === "chapitres")
                    Bureau.panneauChapitres = true;
                else
                    Bureau.ranger = true;
            }
        }
    }
}
