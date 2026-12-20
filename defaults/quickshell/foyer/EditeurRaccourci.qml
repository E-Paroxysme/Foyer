// Géré par Foyer. Réglages › Souris et clavier : changer un raccourci.
// Les touches de modification se choisissent en boutons (Super, Ctrl, Alt, Maj) et
// la touche principale s'appuie seule : une combinaison déjà prise par Hyprland
// ne serait sinon jamais reçue ici. La vérification (combinaison libre ?) et
// l'écriture sont faites par « foyer-reglages raccourci ».
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: editeur
    required property var reglages
    required property string origine          // combinaison d'origine (raccourcis.lua)
    property string actuelle: origine          // combinaison en vigueur
    signal fini
    spacing: 8

    readonly property var parties: actuelle.split(" + ")
    property bool superOn: parties.indexOf("SUPER") >= 0
    property bool ctrlOn: parties.indexOf("CTRL") >= 0
    property bool altOn: parties.indexOf("ALT") >= 0
    property bool majOn: parties.indexOf("SHIFT") >= 0
    property string touche: parties[parties.length - 1]
    readonly property string combinaison: (superOn ? ["SUPER"] : []).concat(ctrlOn ? ["CTRL"] : [], altOn ? ["ALT"] : [], majOn ? ["SHIFT"] : [], [touche]).join(" + ")

    // Touche Qt → nom de touche d'Hyprland (xkb)
    function nomTouche(e) {
        const k = e.key;
        if (k >= Qt.Key_A && k <= Qt.Key_Z) return String.fromCharCode(k);
        if (k >= Qt.Key_0 && k <= Qt.Key_9) return String.fromCharCode(k);
        if (k >= Qt.Key_F1 && k <= Qt.Key_F12) return "F" + (k - Qt.Key_F1 + 1);
        const speciales = {};
        speciales[Qt.Key_Space] = "SPACE"; speciales[Qt.Key_Return] = "RETURN"; speciales[Qt.Key_Enter] = "RETURN";
        speciales[Qt.Key_Tab] = "TAB"; speciales[Qt.Key_Backspace] = "BackSpace"; speciales[Qt.Key_Delete] = "Delete";
        speciales[Qt.Key_Home] = "Home"; speciales[Qt.Key_End] = "End"; speciales[Qt.Key_Insert] = "Insert";
        speciales[Qt.Key_PageUp] = "Prior"; speciales[Qt.Key_PageDown] = "Next"; speciales[Qt.Key_Print] = "Print";
        speciales[Qt.Key_Left] = "left"; speciales[Qt.Key_Right] = "right"; speciales[Qt.Key_Up] = "up"; speciales[Qt.Key_Down] = "down";
        if (speciales[k]) return speciales[k];
        const ponctuation = { ".": "period", ",": "comma", ";": "semicolon", ":": "colon", "!": "exclam", "-": "minus",
                              "+": "plus", "=": "equal", "/": "slash", "*": "asterisk", "²": "code:49" };
        return ponctuation[e.text] || "";
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        Bouton { texte: "Super"; plein: editeur.superOn; onClic: editeur.superOn = !editeur.superOn }
        Bouton { texte: "Ctrl"; plein: editeur.ctrlOn; onClic: editeur.ctrlOn = !editeur.ctrlOn }
        Bouton { texte: "Alt"; plein: editeur.altOn; onClic: editeur.altOn = !editeur.altOn }
        Bouton { texte: Langue.t("Maj"); plein: editeur.majOn; onClic: editeur.majOn = !editeur.majOn }
        Text { text: "+"; color: Theme.discret; font.family: Theme.police; font.pixelSize: 14 }
        // Zone qui écoute la touche principale
        Rectangle {
            id: zoneTouche
            Layout.fillWidth: true
            implicitHeight: 32
            radius: Theme.arrondiLigne
            color: zoneTouche.activeFocus ? Theme.carteChoisie : Theme.voile(0.06)
            border.width: zoneTouche.activeFocus ? 2 : 1
            border.color: zoneTouche.activeFocus ? Theme.accent : Theme.trait
            focus: true
            Component.onCompleted: forceActiveFocus()
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) {
                    editeur.fini();
                } else {
                    const n = editeur.nomTouche(e);
                    if (n !== "")
                        editeur.touche = n;
                }
                e.accepted = true;
            }
            Text {
                anchors.centerIn: parent
                text: zoneTouche.activeFocus ? Langue.t("Appuie sur une touche : ") + editeur.reglages.touchesLisibles(editeur.touche)
                                             : editeur.reglages.touchesLisibles(editeur.touche)
                color: Theme.texte
                font.family: Theme.policeMono
                font.pixelSize: 12
            }
            MouseArea { anchors.fill: parent; onClicked: zoneTouche.forceActiveFocus() }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Text {
            Layout.fillWidth: true
            text: editeur.reglages.touchesLisibles(editeur.combinaison)
            color: Theme.accentTexte
            font.family: Theme.policeMono
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Lien {
            visible: editeur.actuelle !== editeur.origine
            texte: Langue.t("D'origine (%1)").arg(editeur.reglages.touchesLisibles(editeur.origine))
            onClic: {
                editeur.reglages.agir(["raccourci", editeur.origine, editeur.origine], null, "stderr");
                editeur.fini();
            }
        }
        Bouton { texte: Langue.t("Annuler"); onClic: editeur.fini() }
        Bouton {
            texte: Langue.t("Enregistrer")
            plein: true
            onClic: {
                if (editeur.combinaison !== editeur.actuelle)
                    editeur.reglages.agir(["raccourci", editeur.origine, editeur.combinaison], null, "stderr");
                editeur.fini();
            }
        }
    }
}
