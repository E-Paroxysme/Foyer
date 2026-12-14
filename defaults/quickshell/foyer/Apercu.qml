// Géré par Foyer. Super + W : toutes les fenêtres ouvertes en vignettes vivantes,
// celles du bureau actuel d'abord. Clic ou Entrée : y aller ; clic du milieu ou
// « × » : fermer ; flèches pour se déplacer ; Échap pour quitter.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: apercu
    property bool ouvert: false
    property int choix: 0
    property var liste: []

    visible: ouvert
    color: "transparent"
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    WlrLayershell.namespace: "foyer-apercu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function lister() {
        const actuel = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1;
        const hypr = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        const res = [];
        for (const h of hypr) {
            if (!h.wayland || !h.workspace || h.workspace.id <= 0)
                continue;
            res.push({ fenetre: h.wayland, bureau: h.workspace.id, actuel: h.workspace.id === actuel });
        }
        res.sort((a, b) => (b.actuel - a.actuel) || (a.bureau - b.bureau));
        return res;
    }
    function basculer() {
        if (ouvert) {
            ouvert = false;
            return;
        }
        if (Hyprland.refreshToplevels)
            Hyprland.refreshToplevels();
        liste = lister();
        choix = Math.max(0, liste.findIndex(e => e.fenetre.activated));
        ouvert = true;
        Qt.callLater(() => fond.forceActiveFocus());
    }
    function aller(i) {
        const e = liste[i];
        ouvert = false;
        if (e)
            e.fenetre.activate();
    }
    function fermerFenetre(i) {
        const e = liste[i];
        if (!e)
            return;
        e.fenetre.close();
        liste = liste.filter((_, j) => j !== i);
        choix = Math.min(choix, liste.length - 1);
        if (liste.length === 0)
            ouvert = false;
    }

    // Taille des vignettes : toutes tiennent à l'écran.
    readonly property int colonnes: Math.max(1, Math.min(4, Math.ceil(Math.sqrt(liste.length))))
    readonly property int rangees: Math.max(1, Math.ceil(liste.length / colonnes))
    readonly property real largeurCase: Math.min(420, (width - 96 - (colonnes - 1) * 18) / colonnes)
    readonly property real hauteurCase: Math.min(largeurCase * 0.62 + 40, (height - 160 - (rangees - 1) * 18) / rangees)

    Rectangle {
        id: fond
        anchors.fill: parent
        color: Theme.retro ? Qt.rgba(0.85, 0.84, 0.81, 0.92) : Qt.rgba(0.05, 0.05, 0.06, 0.82)
        focus: true
        Keys.onPressed: ev => {
            const n = apercu.liste.length;
            if (ev.key === Qt.Key_Escape)
                apercu.ouvert = false;
            else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter || ev.key === Qt.Key_Space)
                apercu.aller(apercu.choix);
            else if (ev.key === Qt.Key_Right || ev.key === Qt.Key_Tab)
                apercu.choix = (apercu.choix + 1) % Math.max(1, n);
            else if (ev.key === Qt.Key_Left)
                apercu.choix = (apercu.choix - 1 + n) % Math.max(1, n);
            else if (ev.key === Qt.Key_Down)
                apercu.choix = Math.min(n - 1, apercu.choix + apercu.colonnes);
            else if (ev.key === Qt.Key_Up)
                apercu.choix = Math.max(0, apercu.choix - apercu.colonnes);
            else if (ev.key === Qt.Key_Delete)
                apercu.fermerFenetre(apercu.choix);
            else
                return;
            ev.accepted = true;
        }
        MouseArea {
            anchors.fill: parent
            onClicked: apercu.ouvert = false
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 34
            text: apercu.liste.length === 0 ? Langue.t("AUCUNE FENÊTRE OUVERTE") : apercu.liste.length + Langue.t(" FENÊTRE") + (apercu.liste.length > 1 ? "S" : "") + Langue.t("  ·  ENTRÉE POUR Y ALLER  ·  SUPPR POUR FERMER")
            color: Theme.retro ? Theme.etiquette : Theme.discret
            font.family: Theme.policeMono
            font.pixelSize: 11
            font.letterSpacing: 2
        }

        Grid {
            anchors.centerIn: parent
            columns: apercu.colonnes
            spacing: 18
            Repeater {
                model: apercu.liste
                delegate: Rectangle {
                    id: vignette
                    required property var modelData
                    required property int index
                    readonly property bool choisie: apercu.choix === index
                    width: apercu.largeurCase
                    height: apercu.hauteurCase
                    radius: Theme.retro ? 14 : 12
                    color: Theme.retro ? Theme.module : Theme.panneau
                    border.width: choisie ? 2.5 : 1
                    border.color: choisie ? Theme.accent : Theme.bordModule
                    scale: zone.pressed ? 0.98 : 1
                    Behavior on scale { NumberAnimation { duration: 90 } }

                    RowLayout {
                        id: entete
                        x: 12
                        y: 8
                        width: parent.width - 24
                        height: 24
                        spacing: 8
                        Rectangle {
                            Layout.preferredWidth: 7
                            Layout.preferredHeight: 7
                            radius: 4
                            color: vignette.modelData.actuel ? Theme.accent : Theme.voile(0.2)
                        }
                        Text {
                            Layout.fillWidth: true
                            text: vignette.modelData.fenetre.title || vignette.modelData.fenetre.appId || Langue.t("Fenêtre")
                            color: Theme.texte
                            font.family: Theme.police
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }
                        Text {
                            text: "B" + vignette.modelData.bureau
                            color: Theme.discret
                            font.family: Theme.policeMono
                            font.pixelSize: 10
                            font.letterSpacing: 1
                        }
                        Rectangle {
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                            radius: 10
                            color: zoneFermer.containsMouse ? Theme.alerte : Theme.voile(0.08)
                            Text {
                                anchors.centerIn: parent
                                text: "×"
                                color: zoneFermer.containsMouse ? "white" : Theme.texte
                                font.pixelSize: 14
                            }
                            MouseArea {
                                id: zoneFermer
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: apercu.fermerFenetre(vignette.index)
                            }
                        }
                    }

                    Rectangle {
                        id: cadre
                        x: 8
                        y: entete.y + entete.height + 6
                        width: parent.width - 16
                        height: parent.height - y - 8
                        radius: 8
                        color: Theme.retro ? Theme.creux : Qt.rgba(0, 0, 0, 0.3)
                        clip: true
                        ScreencopyView {
                            // Taille naturelle de la fenêtre, réduite pour tenir dans le cadre
                            anchors.centerIn: parent
                            constraintSize: Qt.size(cadre.width, cadre.height)
                            captureSource: apercu.ouvert ? vignette.modelData.fenetre : null
                            live: true
                            paintCursor: false
                        }
                    }

                    MouseArea {
                        id: zone
                        anchors.fill: parent
                        anchors.topMargin: 34
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onEntered: apercu.choix = vignette.index
                        onClicked: ev => {
                            if (ev.button === Qt.MiddleButton)
                                apercu.fermerFenetre(vignette.index);
                            else
                                apercu.aller(vignette.index);
                        }
                    }
                }
            }
        }
    }
}
