// Géré par Foyer. Super + Ctrl + Espace : carrousel des fonds d'écran, au
// milieu de l'écran. ← → (ou la molette) pour choisir, Entrée ou clic pour
// appliquer (changement en fondu), Échap pour quitter. Les images du dossier
// Images › Fonds passent en premier ; la dernière case ouvre ce dossier.
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: fonds
    property bool ouvert: false
    property var liste: []
    property string actuel: ""          // image d'origine du fond actuel (fond.source)
    readonly property string outil: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-reglages"
    readonly property int nb: liste.length + 1     // + la case « dossier »
    readonly property bool logiciel: GraphicsInfo.api === GraphicsInfo.Software

    visible: ouvert
    color: "transparent"
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    WlrLayershell.namespace: "foyer-fonds"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    FileView {
        id: source
        path: Quickshell.env("HOME") + "/.config/foyer/fond.source"
        printErrors: false
        onLoaded: fonds.actuel = text().trim()
    }
    Commande {
        id: lecture
        nom: "fonds d'écran (carrousel)"
        commande: [fonds.outil, "images"]
        onResultat: d => {
            fonds.liste = d && d.length !== undefined ? Array.from(d) : [];
            const i = fonds.liste.indexOf(fonds.actuel);
            vue.currentIndex = i >= 0 ? i : 0;
            vue.positionViewAtIndex(vue.currentIndex, ListView.Center);
        }
    }

    function basculer() {
        if (ouvert) {
            ouvert = false;
            return;
        }
        source.reload();
        lecture.lancer();
        ouvert = true;
        Qt.callLater(() => vue.forceActiveFocus());
    }
    function appliquer(i) {
        ouvert = false;
        if (i >= liste.length) {
            Quickshell.execDetached([outil, "dossier-fonds"]);
            return;
        }
        if (liste[i] === actuel)
            return;
        actuel = liste[i];
        Quickshell.execDetached([outil, "fond", liste[i]]);
    }
    function nomDe(chemin) {
        const n = String(chemin).split("/").pop();
        return n.replace(/\.[^.]+$/, "").replace(/[-_]+/g, " ");
    }

    // Voile : un clic à côté ferme.
    Rectangle {
        anchors.fill: parent
        color: Theme.clair ? Qt.rgba(0.85, 0.84, 0.81, 0.7) : Qt.rgba(0.03, 0.03, 0.04, 0.62)
        opacity: fonds.ouvert ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duree / 2 } }
        MouseArea {
            anchors.fill: parent
            onClicked: fonds.ouvert = false
            onWheel: w => {
                if (w.angleDelta.y < 0 || w.angleDelta.x < 0) vue.incrementCurrentIndex();
                else vue.decrementCurrentIndex();
            }
        }
    }

    readonly property real grandeL: Math.min(560, width * 0.36)
    readonly property real grandeH: Math.round(grandeL * 9 / 16)
    readonly property real petiteL: Math.round(grandeL * 0.55)

    ListView {
        id: vue
        anchors.centerIn: parent
        width: parent.width
        height: fonds.grandeH + 20
        orientation: ListView.Horizontal
        spacing: 18
        model: fonds.nb
        clip: false
        focus: true
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: (width - fonds.grandeL) / 2
        preferredHighlightEnd: (width + fonds.grandeL) / 2
        highlightMoveDuration: Theme.duree > 0 ? 240 : 0
        boundsBehavior: Flickable.StopAtBounds
        Keys.onEscapePressed: fonds.ouvert = false
        Keys.onReturnPressed: fonds.appliquer(currentIndex)
        Keys.onEnterPressed: fonds.appliquer(currentIndex)
        Keys.onSpacePressed: fonds.appliquer(currentIndex)
        Keys.onUpPressed: decrementCurrentIndex()
        Keys.onDownPressed: incrementCurrentIndex()
        Keys.onTabPressed: incrementCurrentIndex()
        Keys.onBacktabPressed: decrementCurrentIndex()

        delegate: Item {
            id: caseFond
            required property int index
            readonly property bool choisie: ListView.isCurrentItem
            readonly property bool dossier: index >= fonds.liste.length
            readonly property string chemin: dossier ? "" : fonds.liste[index]
            width: choisie ? fonds.grandeL : fonds.petiteL
            height: vue.height
            Behavior on width { NumberAnimation { duration: Theme.duree > 0 ? 200 : 0; easing.type: Easing.OutCubic } }

            Rectangle {
                id: cadre
                anchors.centerIn: parent
                width: parent.width
                height: caseFond.choisie ? fonds.grandeH : Math.round(fonds.petiteL * 9 / 16)
                Behavior on height { NumberAnimation { duration: Theme.duree > 0 ? 200 : 0; easing.type: Easing.OutCubic } }
                radius: Theme.arrondiCarte
                color: Theme.panneau
                opacity: caseFond.choisie ? 1 : 0.6
                border.width: caseFond.choisie ? 3 : 1
                border.color: caseFond.choisie ? Theme.accent : Theme.trait
                // Image aux coins arrondis (masque), sous le bord d'accent.
                Image {
                    id: vignette
                    visible: false
                    anchors.fill: parent
                    source: caseFond.dossier ? "" : Foyer.vignetteFond(caseFond.chemin)
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 640
                    asynchronous: true
                }
                Rectangle {
                    id: masque
                    anchors.fill: parent
                    radius: cadre.radius
                    visible: false
                    layer.enabled: true
                }
                // Rendu logiciel (machine virtuelle) : pas d'effets, image aux coins carrés.
                Image {
                    anchors.fill: parent
                    anchors.margins: cadre.border.width
                    visible: fonds.logiciel && !caseFond.dossier
                    source: vignette.source
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 640
                    asynchronous: true
                }
                MultiEffect {
                    anchors.fill: parent
                    visible: !fonds.logiciel && !caseFond.dossier && vignette.status === Image.Ready
                    source: vignette
                    maskEnabled: true
                    maskSource: masque
                }
                Rectangle {
                    anchors.fill: parent
                    radius: cadre.radius
                    color: "transparent"
                    border.width: cadre.border.width
                    border.color: cadre.border.color
                }
                // Fond animé (GIF, vidéo) : petit triangle « lecture » en bas à gauche.
                Rectangle {
                    visible: !caseFond.dossier && Foyer.fondAnime(caseFond.chemin)
                    anchors { left: parent.left; bottom: parent.bottom; margins: 10 }
                    width: 26; height: 26; radius: 13
                    color: Theme.panneau
                    Icone { anchors.centerIn: parent; trace: "M9 7l8 5-8 5z"; taille: 14; couleur: Theme.texte }
                }
                // Le fond actuel : un petit point d'accent dans le coin.
                Rectangle {
                    visible: !caseFond.dossier && caseFond.chemin === fonds.actuel
                    anchors { right: parent.right; top: parent.top; margins: 12 }
                    width: 14; height: 14; radius: 7
                    color: Theme.accent
                    border.width: 2
                    border.color: Theme.surAccent
                }
                ColumnLayout {
                    visible: caseFond.dossier
                    anchors.centerIn: parent
                    spacing: 8
                    Icone {
                        Layout.alignment: Qt.AlignHCenter
                        trace: "M3 6h6l2 2h10v11H3z M12 11v5 M9.5 13.5h5"
                        taille: 34
                        couleur: Theme.texte
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Langue.t("Dossier Fonds")
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 13
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (caseFond.choisie)
                            fonds.appliquer(caseFond.index);
                        else
                            vue.currentIndex = caseFond.index;
                    }
                }
            }
        }
    }

    // Nom de l'image choisie, sous le carrousel.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: vue.bottom
        anchors.topMargin: 14
        visible: fonds.liste.length > 0 && vue.currentIndex < fonds.liste.length
        width: nomFond.width + 28
        height: 32
        radius: 16
        color: Theme.panneau
        Text {
            id: nomFond
            anchors.centerIn: parent
            text: fonds.nomDe(fonds.liste[vue.currentIndex] || "")
            color: Theme.texte
            font.family: Theme.police
            font.pixelSize: 13
            elide: Text.ElideMiddle
            width: Math.min(implicitWidth, 420)
        }
    }
}
