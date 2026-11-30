// Géré par Foyer. Outils de présentation pour le vidéoprojecteur :
// - écran noir (Super+Alt+B) : le projecteur affiche du noir, ton écran reste normal ;
// - figer (Super+Alt+F) : le projecteur garde l'image du moment pendant que tu
//   prépares la suite sur ton écran (corriger, chercher un fichier…) ;
// - loupe (Super+Alt+Z, Super+Alt+plus/moins) : zoom autour du pointeur, visible
//   au projecteur, pour montrer un détail.
// Rappuyer (ou clic sur le témoin dans la pastille) reprend la projection.
// En mode « Dupliquer », le projecteur n'est pas un écran à part : on passe un
// instant en « Étendre » pour y poser le noir ou l'image figée, puis on revient
// en « Dupliquer » à la reprise.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: proj

    property string etat: ""                // "" | "noir" | "fige"
    property string attente: ""             // action en préparation (capture, passage en Étendre)
    property bool revenirEnDuplique: false
    property real loupe: 1
    property int marque: 0                  // pour recharger l'image figée
    readonly property string reglages: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-reglages"
    readonly property string fichier: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/foyer-projecteur.png"

    function externe(nom) {
        return !/^(eDP|LVDS|DSI)/.test(String(nom));
    }
    function noir() {
        basculer("noir");
    }
    function figer() {
        basculer("fige");
    }
    function basculer(e) {
        if (etat === e)
            reprendre();
        else if (etat === "fige" && e === "noir")
            etat = "noir";                         // passer au noir depuis l'image figée
        else if (etat === "" && attente === "")
            demarrer(e);
    }
    function demarrer(e) {
        attente = e;
        lectureMode.running = false;
        lectureMode.running = true;
    }
    function reprendre() {
        etat = "";
        attente = "";
        if (revenirEnDuplique) {
            revenirEnDuplique = false;
            Quickshell.execDetached([reglages, "projection", "dupliquer"]);
        }
    }
    function regler(f) {
        loupe = Math.max(1, Math.min(4, Math.round(f * 2) / 2));
        Quickshell.execDetached(["hyprctl", "eval", "hl.config({ cursor = { zoom_factor = " + loupe + " } })"]);
    }
    function basculerLoupe() {
        regler(loupe > 1 ? 1 : 2);
    }

    // 1. Où en est l'affichage ?
    Process {
        id: lectureMode
        command: [proj.reglages, "projection", "etat"]
        stdout: StdioCollector {
            onStreamFinished: {
                let e = { mode: "interne", externes: 0 };
                try {
                    e = JSON.parse(text);
                } catch (err) {}
                if (!e.externes || e.mode === "interne") {
                    proj.attente = "";
                    Quickshell.execDetached(["notify-send", "-a", "Foyer", "Présentation", "Aucun projecteur actif : Super+P pour choisir l'affichage."]);
                    return;
                }
                proj.revenirEnDuplique = e.mode === "dupliquer";
                if (proj.attente === "fige") {
                    // En duplication, le projecteur montre l'écran du PC : on capture celui-ci.
                    const sources = Quickshell.screens.map(s => s.name);
                    const source = e.mode === "dupliquer" ? (sources.find(n => !proj.externe(n)) || "") : (sources.find(n => proj.externe(n)) || "");
                    capture.command = source ? ["grim", "-o", source, proj.fichier] : ["grim", proj.fichier];
                    capture.running = true;
                } else {
                    proj.poser();
                }
            }
        }
    }
    // 2. Image figée
    Process {
        id: capture
        onExited: code => {
            if (code === 0) {
                proj.marque++;
                proj.poser();
            } else {
                proj.attente = "";
                Quickshell.execDetached(["notify-send", "-a", "Foyer", "Présentation", "Impossible de figer l'image (grim)."]);
            }
        }
    }
    // 3. Noir ou image sur le projecteur (passage en Étendre si besoin)
    function poser() {
        if (revenirEnDuplique)
            Quickshell.execDetached([reglages, "projection", "etendre"]);
        etat = attente;
        attente = "";
    }

    // Projecteur débranché : plus rien à masquer
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name === "monitorremoved" || ev.name === "monitorremovedv2") {
                proj.etat = "";
                proj.attente = "";
                proj.revenirEnDuplique = false;
            }
        }
    }

    Variants {
        model: Quickshell.screens.filter(s => proj.externe(s.name))
        delegate: PanelWindow {
            required property var modelData
            screen: modelData
            visible: proj.etat !== ""
            color: "black"
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            WlrLayershell.namespace: "foyer-projecteur"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            Image {
                anchors.fill: parent
                visible: proj.etat === "fige"
                source: proj.etat === "fige" ? "file://" + proj.fichier + "?" + proj.marque : ""
                fillMode: Image.PreserveAspectFit
                cache: false
                asynchronous: true
            }
        }
    }

    IpcHandler {
        target: "presentation"
        function noir(): void {
            proj.noir();
        }
        function figer(): void {
            proj.figer();
        }
        function reprendre(): void {
            proj.reprendre();
        }
        function loupe(): void {
            proj.basculerLoupe();
        }
        function loupePlus(): void {
            proj.regler(proj.loupe + 0.5);
        }
        function loupeMoins(): void {
            proj.regler(proj.loupe - 0.5);
        }
    }
}
