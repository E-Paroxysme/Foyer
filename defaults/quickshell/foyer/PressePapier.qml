// Géré par Foyer. Vue « Presse-papier » du hub : ce qui a été copié depuis
// l'ouverture de session (cliphist), et des textes épinglés qui restent.
// Entrée ou clic : l'élément revient dans le presse-papier, le hub se ferme,
// on colle avec Ctrl+V. Travail fait par bin/foyer-presse-papier.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: pp
    property bool actif: false
    property real hauteur: 520
    signal fermer
    signal copie                     // le hub se ferme

    readonly property string outil: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-presse-papier"
    property var epingles: []
    property var historique: []
    property bool charge: false
    property int choix: 0
    property string message: ""

    // Liste affichée : épinglés puis historique, filtrés
    readonly property var lignes: {
        const q = normaliser(filtre.text.trim());
        const res = [];
        epingles.forEach((t, i) => res.push({ genre: "epingle", index: i, texte: t, image: false }));
        historique.forEach(h => res.push({ genre: "historique", id: h.id, texte: h.texte, image: h.image }));
        return q === "" ? res : res.filter(l => normaliser(l.texte).includes(q));
    }
    implicitHeight: hauteur

    function normaliser(t) {
        return String(t || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
    }
    function ouvrir() {
        filtre.text = "";
        choix = 0;
        message = "";
        actualiser();
        filtre.forceActiveFocus();
    }
    function actualiser() {
        lecture.lancer();
    }
    function lancer(args, puis) {
        const p = action.createObject(pp, { command: [outil].concat(args) });
        p.fini.connect(() => {
            if (puis)
                puis();
            p.destroy();
        });
        p.running = true;
    }
    function copier(l) {
        if (!l)
            return;
        lancer(l.genre === "epingle" ? ["copier-epingle", String(l.index)] : ["copier", String(l.id)]);
        pp.copie();
    }
    function basculerEpingle(l) {
        if (!l)
            return;
        if (l.genre === "epingle")
            lancer(["desepingler", String(l.index)], actualiser);
        else if (l.image)
            message = Langue.t("Seuls les textes peuvent être épinglés.");
        else
            lancer(["epingler", String(l.id)], actualiser);
    }
    function supprimer(l) {
        if (!l)
            return;
        lancer(l.genre === "epingle" ? ["desepingler", String(l.index)] : ["supprimer", String(l.id)], actualiser);
    }
    function bouger(sens) {
        if (lignes.length === 0)
            return;
        choix = Math.max(0, Math.min(lignes.length - 1, choix + sens));
        liste.positionViewAtIndex(choix, ListView.Contain);
    }

    Commande {
        id: lecture
        nom: "presse-papier"
        format: "texte"
        commande: [pp.outil, "liste"]
        onResultat: text => {
                try {
                    const d = JSON.parse(text);
                    pp.epingles = d.epingles || [];
                    pp.historique = d.historique || [];
                } catch (e) {
                    pp.epingles = [];
                    pp.historique = [];
                }
                pp.charge = true;
                pp.choix = Math.min(pp.choix, Math.max(0, pp.lignes.length - 1));
            }
    }
    Component {
        id: action
        Process {
            signal fini
            onExited: fini()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        EnteteVue {
            visible: Theme.retro
            Layout.fillWidth: true
            titre: Langue.t("PRESSE-PAPIER")
            detail: pp.historique.length + Langue.t(" COPIÉ") + (pp.historique.length > 1 ? "S" : "") + " · " + pp.epingles.length + Langue.t(" ÉPINGLÉ") + (pp.epingles.length > 1 ? "S" : "")
            onRetour: pp.fermer()
        }
        RowLayout {
            visible: !Theme.retro
            Layout.fillWidth: true
            spacing: 12
            Bouton {
                glyphe: "‹"
                rond: true
                onClic: pp.fermer()
            }
            Text {
                text: Langue.t("Presse-papier")
                color: Theme.texte
                font.family: Theme.police
                font.pixelSize: 22
                font.weight: Font.DemiBold
            }
            Text {
                text: pp.historique.length + Langue.t(" copié") + (pp.historique.length > 1 ? "s" : "") + ", " + pp.epingles.length + Langue.t(" épinglé") + (pp.epingles.length > 1 ? "s" : "")
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 13
            }
            Item { Layout.fillWidth: true }
        }

        // Filtre
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 40
            radius: Theme.retro ? 10 : 12
            color: Theme.fondCreux
            border.width: 1
            border.color: filtre.activeFocus ? Theme.accent : Theme.bordModule
            TextField {
                id: filtre
                anchors.fill: parent
                anchors.leftMargin: 6
                background: null
                placeholderText: Theme.retro ? Langue.t("FILTRER…") : Langue.t("Filtrer…")
                placeholderTextColor: Theme.paleModule
                color: Theme.encreModule
                font.family: Theme.policeEtiquette
                font.pixelSize: 14
                onTextChanged: pp.choix = 0
                Keys.onEscapePressed: pp.fermer()
                Keys.onUpPressed: pp.bouger(-1)
                Keys.onDownPressed: pp.bouger(1)
                Keys.onReturnPressed: pp.copier(pp.lignes[pp.choix])
                Keys.onEnterPressed: pp.copier(pp.lignes[pp.choix])
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Delete) {
                        pp.supprimer(pp.lignes[pp.choix]);
                        e.accepted = true;
                    } else if (e.key === Qt.Key_E && (e.modifiers & Qt.ControlModifier)) {
                        pp.basculerEpingle(pp.lignes[pp.choix]);
                        e.accepted = true;
                    }
                }
            }
        }

        // Liste et, par-dessus, l'indice « il y a une suite » (pas dans le ListView :
        // il défilerait avec les lignes)
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            ListView {
                id: liste
                anchors.fill: parent
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: pp.actif ? pp.lignes : []
                // Barre toujours visible quand la liste dépasse : on voit qu'il y a une suite
                ScrollBar.vertical: ScrollBar { policy: liste.contentHeight > liste.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff }
                bottomMargin: 8
                delegate: Rectangle {
                    id: ligne
                    required property var modelData
                    required property int index
                    readonly property bool choisie: index === pp.choix
                    width: liste.width - 8
                    implicitHeight: Math.max(46, texteLigne.implicitHeight + 22)
                    radius: Theme.retro ? 10 : Theme.arrondiLigne
                    color: choisie ? (Theme.retro ? Theme.creux : Theme.carteChoisie) : Theme.fondModule
                    border.width: 1
                    border.color: choisie ? Theme.accent : Theme.bordModule

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: pp.choix = ligne.index
                        onClicked: pp.copier(ligne.modelData)
                    }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 6
                        spacing: 10
                        Text {
                            // Repère : épinglé (punaise) ou image
                            visible: ligne.modelData.genre === "epingle" || ligne.modelData.image
                            text: ligne.modelData.genre === "epingle" ? "📌" : "🖼"
                            font.pixelSize: 14
                        }
                        Text {
                            id: texteLigne
                            Layout.fillWidth: true
                            text: ligne.modelData.texte
                            color: ligne.modelData.image ? Theme.paleModule : Theme.encreModule
                            font.family: Theme.police
                            font.pixelSize: 14
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                        // Épingler / désépingler (Ctrl+E)
                        Rectangle {
                            Layout.preferredWidth: 44
                            Layout.preferredHeight: 36
                            radius: 8
                            color: zoneEp.containsMouse ? Theme.fondCreux : "transparent"
                            visible: !ligne.modelData.image
                            Text {
                                anchors.centerIn: parent
                                text: ligne.modelData.genre === "epingle" ? Langue.t("Retirer") : Langue.t("Épingler")
                                color: zoneEp.containsMouse ? Theme.accentTexte : Theme.paleModule
                                font.family: Theme.policeEtiquette
                                font.pixelSize: 11
                            }
                            MouseArea {
                                id: zoneEp
                                anchors.fill: parent
                                anchors.margins: -2
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: pp.basculerEpingle(ligne.modelData)
                            }
                            // Un texte épinglé est gardé sur le disque, contrairement à
                            // l'historique : le rappeler là où on le décide
                            InfoBulle {
                                visible: zoneEp.containsMouse && ligne.modelData.genre !== "epingle"
                                text: Langue.t("Gardé sur le disque, même après redémarrage : n'épingle pas de mot de passe.")
                            }
                            Layout.minimumWidth: 64
                        }
                        // Supprimer (Suppr)
                        Rectangle {
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                            radius: 8
                            visible: ligne.modelData.genre !== "epingle"
                            color: zoneSup.containsMouse ? Theme.fondCreux : "transparent"
                            Icone {
                                anchors.centerIn: parent
                                nom: "fermer"
                                taille: 16
                                couleur: zoneSup.containsMouse ? Theme.alerte : Theme.paleModule
                            }
                            MouseArea {
                                id: zoneSup
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: pp.supprimer(ligne.modelData)
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 40
                    horizontalAlignment: Text.AlignHCenter
                    visible: pp.charge && pp.lignes.length === 0
                    text: filtre.text ? Langue.t("Rien ne correspond.") : Langue.t("Rien de copié depuis l'ouverture de session. Ce que tu copies (Ctrl+C) apparaîtra ici.")
                    color: Theme.paleModule
                    font.family: Theme.police
                    font.pixelSize: 14
                    wrapMode: Text.Wrap
                }
            }
            IndiceSuite {
                vue: liste
                anchors.left: liste.left
                anchors.right: liste.right
                anchors.rightMargin: 12
                anchors.bottom: liste.bottom
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Text {
                Layout.fillWidth: true
                text: pp.message || Langue.t("↵ copier   ·   Ctrl+E épingler   ·   Suppr retirer   ·   l'historique s'efface à chaque session")
                color: Theme.paleModule
                font.family: Theme.police
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }
            Bouton {
                texte: Langue.t("Tout effacer")
                visible: pp.historique.length > 0
                onClic: pp.lancer(["vider"], pp.actualiser)
            }
        }
    }
}
