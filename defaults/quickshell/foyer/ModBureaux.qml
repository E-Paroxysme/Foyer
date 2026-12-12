// Géré par Foyer. Bureaux du hub : raccourcis applications, bureaux, « + », flottant / tuiles.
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
        id: rangBureaux
        visible: !hub.enRecherche
        Layout.fillWidth: true
        spacing: 8
        // Place prise par les bureaux (étiquette, cases, « + ») : ce qui
        // reste décide de ce qu'on montre en plus. La touche « flottant »
        // passe en icône seule avant que quoi que ce soit ne déborde ;
        // les raccourcis d'applications ne viennent que s'il reste la place.
        readonly property int nbBureaux: (Hyprland.workspaces ? Hyprland.workspaces.values : []).filter(w => w.id > 0).length
        readonly property real caseBureau: Theme.retro ? (mod.cran === 2 ? 60 : 52) : (mod.cran === 2 ? 42 : 32)
        // Cases des bureaux et « + »
        readonly property real coeur: nbBureaux * (caseBureau + 8) + (mod.cran === 2 ? 44 : 34) + 8
        readonly property real largeurEtiquette: mesureEtiquette.advanceWidth + 8
        readonly property real flottantLarge: Theme.retro ? (mod.cran === 2 ? 118 : 104) : 100
        // D'abord « flottant » en icône, puis l'étiquette « Bureaux » s'efface
        readonly property bool flottantCompact: largeurEtiquette + coeur + flottantLarge + 8 > width
        readonly property real largeurFlottant: flottantCompact ? 44 : flottantLarge + 8
        readonly property bool etiquetteVisible: largeurEtiquette + coeur + largeurFlottant <= width
        readonly property real base: (etiquetteVisible ? largeurEtiquette : 0) + coeur
        readonly property real occupe: base + largeurFlottant
        TextMetrics {
            id: mesureEtiquette
            text: Theme.retro ? Langue.t("BUREAUX") : Langue.t("Bureaux")
            font.family: Theme.policeDonnees
            font.pixelSize: Theme.retro ? 10 : 12
            font.letterSpacing: Theme.retro ? 1.5 : 0
        }
        readonly property bool placeApplis: mod.cran > 0 && occupe + (Theme.retro ? 158 : 210) <= width
        readonly property bool placeLogitheque: placeApplis && occupe + (Theme.retro ? 158 + 128 : 210 + 120) <= width
        Bouton {
            visible: !Theme.retro && rangBureaux.placeApplis
            texte: Langue.t("Toutes les applications")
            onClic: hub.ouvrirApplications()
        }
        Bouton {
            visible: !Theme.retro && rangBureaux.placeLogitheque
            texte: Langue.t("Logithèque")
            onClic: hub.ouvrirVue("logitheque")
        }
        // Rétro : mêmes touches que le reste du hub (capitales, relief)
        Touche {
            visible: Theme.retro && rangBureaux.placeApplis
            implicitWidth: 150
            implicitHeight: mod.cran === 2 ? 44 : 34
            arrondi: 8
            tailleTexte: 10
            texte: Langue.t("TOUTES LES APPLIS")
            onClic: hub.ouvrirApplications()
        }
        Touche {
            visible: Theme.retro && rangBureaux.placeLogitheque
            implicitWidth: 120
            implicitHeight: mod.cran === 2 ? 44 : 34
            arrondi: 8
            tailleTexte: 10
            texte: Langue.t("LOGITHÈQUE")
            onClic: hub.ouvrirVue("logitheque")
        }
        Item { Layout.fillWidth: true }
        // Bureaux : un clic y va ; « + » en ouvre un nouveau.
        // En rétro : petites touches à LED (allumée = bureau actuel).
        Text {
            visible: rangBureaux.etiquetteVisible
            text: Theme.retro ? Langue.t("BUREAUX") : Langue.t("Bureaux")
            color: Theme.paleModule
            font.family: Theme.policeDonnees
            font.pixelSize: Theme.retro ? 10 : 12
            font.letterSpacing: Theme.retro ? 1.5 : 0
        }
        Repeater {
            model: (Hyprland.workspaces ? Hyprland.workspaces.values : []).filter(w => w.id > 0).sort((a, b) => a.id - b.id)
            delegate: Item {
                id: caseBureau
                required property var modelData
                readonly property bool actuel: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === modelData.id
                // Assez large pour que la LED (en haut à gauche) ne touche pas le chiffre
                implicitWidth: Theme.retro ? (mod.cran === 2 ? 60 : 52) : (mod.cran === 2 ? 42 : 32)
                implicitHeight: Theme.retro ? (mod.cran === 2 ? 44 : 34) : (mod.cran === 2 ? 42 : 32)
                function aller() {
                    hub.executer(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + modelData.id + " })"]);
                    hub.ouvert = false;
                }
                Touche {
                    visible: Theme.retro
                    anchors.fill: parent
                    arrondi: 8
                    tailleTexte: 13
                    texte: String(caseBureau.modelData.id)
                    led: true
                    allumee: caseBureau.actuel
                    onClic: caseBureau.aller()
                }
                Rectangle {
                    visible: !Theme.retro
                    anchors.fill: parent
                    radius: height / 2
                    color: caseBureau.actuel ? Theme.accent : (zoneBureau.containsMouse ? Theme.carteChoisie : Theme.carte)
                    border.width: 1
                    border.color: Theme.trait
                    Text {
                        anchors.centerIn: parent
                        text: caseBureau.modelData.id
                        color: caseBureau.actuel ? Theme.surAccent : Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        id: zoneBureau
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: caseBureau.aller()
                    }
                }
            }
        }
        Touche {
            visible: Theme.retro
            implicitWidth: mod.cran === 2 ? 44 : 34
            implicitHeight: mod.cran === 2 ? 44 : 34
            arrondi: 8
            glyphe: "+"
            tailleIcone: 20
            onClic: {
                hub.executer(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = \"empty\" })"]);
                hub.ouvert = false;
            }
        }
        Bouton {
            visible: !Theme.retro
            glyphe: "+"
            rond: true
            onClic: {
                hub.executer(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = \"empty\" })"]);
                hub.ouvert = false;
            }
        }
        // Mode du bureau actuel : fenêtres en tuiles ou flottantes (Super+T)
        Touche {
            visible: Theme.retro
            implicitWidth: rangBureaux.flottantCompact ? 34 : (mod.cran === 2 ? 118 : 104)
            implicitHeight: mod.cran === 2 ? 44 : 34
            arrondi: 8
            tailleTexte: 10
            texte: rangBureaux.flottantCompact ? "" : Langue.t("FLOTTANT")
            trace: rangBureaux.flottantCompact ? hub.traceFlottant : ""
            tailleIcone: 16
            led: !rangBureaux.flottantCompact
            allumee: hub.bureauFlottant
            accent: rangBureaux.flottantCompact && hub.bureauFlottant
            onClic: hub.basculerBureau()
        }
        Bouton {
            visible: !Theme.retro
            texte: rangBureaux.flottantCompact ? "" : Langue.t("Flottant")
            glyphe: rangBureaux.flottantCompact ? "⧉" : ""
            rond: rangBureaux.flottantCompact
            plein: hub.bureauFlottant
            onClic: hub.basculerBureau()
        }
    }
}
