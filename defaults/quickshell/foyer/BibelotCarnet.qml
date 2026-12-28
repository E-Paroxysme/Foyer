// Géré par Foyer. Bibelot « Carnet » : les notes du hub (~/.config/foyer/notes.txt)
// sur papier ligné. Clic dans la marge : la ligne est faite (« ✓ » devant, barrée) ;
// clic sur le texte : on écrit. Enregistré tout seul.
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io

SocleBibelot {
    id: moi
    property string texte: ""
    property bool ecrire: false
    readonly property int interligne: 28
    readonly property var lignes: texte.replace(/\s+$/, "") === "" ? [] : texte.replace(/\s+$/, "").split("\n")
    readonly property int restantes: lignes.filter(l => l.trim() !== "" && !faite(l)).length
    titre: Langue.t("Carnet")
    detail: ecrire ? Langue.t("Échap : fini") : (restantes > 0 ? String(restantes) : "")
    function faite(l) { return l.indexOf("✓ ") === 0; }
    function garder(t) {
        texte = t;
        fichier.setText(t);
    }
    function finir() {
        if (!ecrire)
            return;
        delai.stop();
        garder(zoneTexte.text);
        ecrire = false;
    }

    FileView {
        id: fichier
        path: Quickshell.env("HOME") + "/.config/foyer/notes.txt"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: if (!moi.ecrire) moi.texte = text()
    }
    Timer {
        id: delai
        interval: 1000
        onTriggered: fichier.setText(zoneTexte.text)
    }

    Rectangle {
        id: feuille
        anchors.fill: parent
        radius: Theme.retro ? 6 : 0
        color: Theme.retro ? Theme.toucheHaut : "transparent"
        border.width: Theme.retro ? 1 : 0
        border.color: Theme.toucheBord
        clip: true
        Repeater {
            model: Theme.retro ? Math.floor(feuille.height / moi.interligne) : 0
            delegate: Rectangle { required property int index; x: 1; y: (index + 1) * moi.interligne; width: feuille.width - 2; height: 1; color: Theme.creux }
        }
        Rectangle { visible: Theme.retro; x: 25; width: 1; height: parent.height; color: Theme.accent; opacity: 0.5 }

        // Fond : clic dans le vide = écrire
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: { moi.ecrire = true; zoneTexte.text = moi.texte; zoneTexte.forceActiveFocus(); zoneTexte.cursorPosition = zoneTexte.length; }
        }
        Text {
            visible: !moi.ecrire && moi.lignes.length === 0
            x: 34
            height: moi.interligne
            width: parent.width - 40
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: Langue.t("Une idée, une liste, un numéro…")
            color: Theme.paleModule
            font.family: Theme.policeDonnees
            font.pixelSize: 13
        }
        ListView {
            anchors.fill: parent
            visible: !moi.ecrire
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            model: moi.lignes
            delegate: Item {
                id: l
                required property string modelData
                required property int index
                readonly property bool fait: moi.faite(modelData)
                width: feuille.width
                height: moi.interligne
                Rectangle {
                    visible: l.modelData.trim() !== ""
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 10; height: 10; radius: 5
                    color: l.fait ? Theme.paleModule : "transparent"
                    border.width: 1.5
                    border.color: l.fait ? Theme.paleModule : Theme.accent
                }
                Text {
                    x: 34
                    width: parent.width - 42
                    height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: l.fait ? l.modelData.slice(2) : l.modelData
                    color: l.fait ? Theme.paleModule : Theme.encreModule
                    font.family: Theme.policeDonnees
                    font.pixelSize: 13
                    font.strikeout: l.fait
                }
                MouseArea {
                    width: 28
                    height: parent.height
                    enabled: l.modelData.trim() !== ""
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const t = moi.lignes.slice();
                        t[l.index] = l.fait ? t[l.index].slice(2) : "✓ " + t[l.index];
                        moi.garder(t.join("\n") + "\n");
                    }
                }
                MouseArea {
                    x: 28
                    width: parent.width - 28
                    height: parent.height
                    cursorShape: Qt.IBeamCursor
                    onClicked: {
                        moi.ecrire = true;
                        zoneTexte.text = moi.texte;
                        zoneTexte.forceActiveFocus();
                        zoneTexte.cursorPosition = moi.lignes.slice(0, l.index + 1).join("\n").length;
                    }
                }
            }
        }
        ScrollView {
            anchors.fill: parent
            anchors.leftMargin: 34
            anchors.rightMargin: 6
            visible: moi.ecrire
            TextArea {
                id: zoneTexte
                topPadding: 5
                leftPadding: 0
                rightPadding: 0
                color: Theme.encreModule
                font.family: Theme.policeDonnees
                font.pixelSize: 13
                wrapMode: TextArea.Wrap
                selectByMouse: true
                background: null
                onTextChanged: if (moi.ecrire && activeFocus) delai.restart()
                onActiveFocusChanged: if (!activeFocus) moi.finir()
                Keys.onEscapePressed: moi.finir()
            }
        }
    }
}
