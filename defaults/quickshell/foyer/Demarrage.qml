// Géré par Foyer. À l'ouverture de la session, une seule fois par démarrage :
// effet « téléviseur » (Allumage.qml) qui enchaîne l'écran de démarrage animé
// et le bureau. Seulement si « foyer demarrage anime » est choisi et que
// l'écran de connexion Foyer n'est pas utilisé (il joue déjà l'effet).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: demarrage
    property bool actif: false
    visible: actif
    color: "transparent"
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    WlrLayershell.namespace: "foyer-demarrage"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: actif ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Vérifie les conditions et pose le témoin « déjà joué » en une fois.
    Process {
        running: true
        command: ["sh", "-c",
            "mkdir -p \"${XDG_RUNTIME_DIR:-/tmp}/foyer\"; t=\"${XDG_RUNTIME_DIR:-/tmp}/foyer/allumage-fait\"; " +
            "[ -e \"$t\" ] && exit 1; : >\"$t\"; " +
            "grep -qx anime \"${XDG_CONFIG_HOME:-$HOME/.config}/foyer/demarrage\" 2>/dev/null || exit 1; " +
            "systemctl is-active --quiet greetd && exit 1; exit 0"]
        onExited: code => {
            if (code === 0) {
                demarrage.actif = true;
                tube.jouer();
            }
        }
    }

    Allumage {
        id: tube
        anchors.fill: parent
        accent: Theme.accent
        focus: true
        onTermine: demarrage.actif = false
    }
}
