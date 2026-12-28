// Géré par Foyer. Tableau des séries suivies : dernier lu (réglable à la main),
// dernier sorti et où, ce qui reste à lire. Clic sur une série : ses sources et
// ses chapitres déjà lus. Ouvert par un clic droit sur le bibelot « Chapitres »
// ou depuis le module du hub ; Échap ou un clic à côté le referme.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: fen
    screen: Bureau.ecran
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "foyer-chapitres"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var donnees: Bureau.chapitres
    readonly property var lignes: donnees.lignes
    property string choisie: ""
    readonly property var serie: lignes.find(s => s.cle === choisie) || null
    property string message: ""
    property bool erreur: false
    function fermer() { valider(); Bureau.panneauChapitres = false; }

    // « Dernier lu » tapé ou cliqué : envoyé quand on s'arrête (pas à chaque clic)
    property string brouillonCle: ""
    property string brouillon: ""
    Timer { id: attente; interval: 700; onTriggered: fen.valider() }
    function regler(cle, v) {
        if (brouillonCle !== "" && brouillonCle !== cle)
            valider();
        brouillonCle = cle;
        brouillon = v;
        attente.restart();
    }
    function valider() {
        attente.stop();
        const v = brouillon.replace(",", ".").trim();
        if (brouillonCle !== "" && (v === "" || /^\d{1,5}(\.\d{1,2})?$/.test(v)))
            donnees.action(["lu", brouillonCle, v === "" ? "-" : v]);
        brouillonCle = "";
    }
    function lu(s) { return brouillonCle === s.cle ? brouillon : (s.lu === null ? "" : String(s.lu)); }

    // Ajouts : la page est lue avant d'être acceptée, la réponse dit pourquoi sinon
    Commande {
        id: ajout
        nom: "chapitres"
        format: "texte"
        delai: 90000
        property var suite: null
        onResultat: { fen.message = Langue.t("C'est ajouté."); fen.erreur = false; if (suite) suite(); }
        onEchec: r => { fen.message = r; fen.erreur = true; }
        function faire(args, apres) {
            suite = apres;
            commande = [fen.donnees.outil].concat(args);
            fen.message = Langue.t("Lecture de la page…");
            fen.erreur = false;
            lancer();
        }
    }

    component Titre: Text {
        property string libelle
        text: Theme.retro ? libelle.toUpperCase() : libelle
        color: Theme.paleModule
        font.family: Theme.police
        font.pixelSize: Theme.retro ? 11 : 12
        font.weight: Font.DemiBold
        font.letterSpacing: Theme.retro ? 1.5 : 0
    }
    component Trait: Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.bordModule }
    component Cadre: Rectangle {
        radius: Theme.retro ? 18 : Theme.arrondiCarte
        color: Theme.retro ? Theme.coque : Theme.panneau
        border.width: 1
        border.color: Theme.retro ? Theme.toucheBord : Theme.trait
        Rectangle { visible: Theme.retro; z: -1; anchors.fill: parent; anchors.topMargin: 12; anchors.bottomMargin: -6; radius: 18; color: Theme.toucheOmbre }
        MouseArea { anchors.fill: parent; z: -1; acceptedButtons: Qt.AllButtons }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.voile(0.0)
        focus: true
        Keys.onEscapePressed: fen.fermer()
        MouseArea { anchors.fill: parent; onClicked: fen.fermer() }

        Row {
            anchors.centerIn: parent
            spacing: 16
            // ================= Le tableau =================
            Cadre {
                id: tableau
                objectName: "tableauSeries"
                width: Math.min(700, fen.width - 60 - (fen.serie ? 376 : 0))
                height: Math.min(fen.height - 100, colT.implicitHeight + 44)
                ColumnLayout {
                    id: colT
                    x: 24
                    y: 20
                    width: parent.width - 48
                    height: parent.height - 44
                    spacing: 0
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 14
                        spacing: 9
                        Rectangle { visible: Theme.retro; width: 9; height: 9; radius: 5; color: fen.donnees.nouveaux > 0 ? Theme.accent : Theme.ledEteinte }
                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: Theme.retro ? (Langue.t("Chapitres") + "  ·  " + fen.donnees.etat).toUpperCase() : Langue.t("Chapitres") + "  ·  " + fen.donnees.etat; color: Theme.encreModule; font.family: Theme.police; font.pixelSize: Theme.retro ? 12 : 15; font.weight: Font.DemiBold; font.letterSpacing: Theme.retro ? 1.5 : 0 }
                        Bouton { icone: "fermer"; onClic: fen.fermer() }
                    }
                    RowLayout {
                        visible: fen.lignes.length > 0
                        Layout.fillWidth: true
                        Layout.bottomMargin: 6
                        spacing: 12
                        Titre { libelle: Langue.t("Série"); Layout.fillWidth: true }
                        Titre { libelle: Langue.t("Dernier lu"); Layout.preferredWidth: 150; horizontalAlignment: Text.AlignHCenter }
                        Titre { libelle: Langue.t("Dernier sorti"); Layout.preferredWidth: 150 }
                        Item { Layout.preferredWidth: 96 }
                    }
                    ListView {
                        id: liste
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredHeight: count * 54
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: fen.lignes.length
                        delegate: Rectangle {
                            id: ligne
                            required property int index
                            readonly property var s: fen.lignes[index] || ({ nom: "", cle: "", lu: null, dernier: null, reste: 0, sources: [] })
                            readonly property bool choisie: fen.choisie === s.cle
                            width: liste.width
                            height: 54
                            radius: 9
                            color: choisie ? (Theme.retro ? Theme.toucheHaut : Theme.voile(0.09)) : (zoneL.containsMouse ? Theme.voile(0.04) : "transparent")
                            Rectangle { width: parent.width; height: 1; color: Theme.bordModule; visible: !ligne.choisie }
                            MouseArea {
                                id: zoneL
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { fen.choisie = ligne.choisie ? "" : ligne.s.cle; fen.message = ""; confirme.arme = false; }
                            }
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 12
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10
                                    Rectangle { width: 9; height: 9; radius: 5; color: ligne.s.introuvable ? Theme.alerte : (ligne.s.reste > 0 ? Theme.accent : Theme.ledEteinte) }
                                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: ligne.s.nom; color: Theme.encreModule; font.family: Theme.police; font.pixelSize: 14; font.weight: Font.Medium }
                                }
                                // Dernier lu : − numéro +, ou au clavier
                                RowLayout {
                                    Layout.preferredWidth: 150
                                    Layout.maximumWidth: 150
                                    spacing: 5
                                    Bouton { texte: "−"; implicitWidth: 30; implicitHeight: 30; actif: fen.lu(ligne.s) !== ""; onClic: fen.regler(ligne.s.cle, String(Math.max(0, Math.ceil(Number(fen.lu(ligne.s).replace(",", ".")) || 0) - 1))) }
                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 34
                                        radius: 7
                                        color: Theme.retro ? Theme.afficheur : Theme.voile(0.07)
                                        border.width: champ.activeFocus ? 2 : 1
                                        border.color: champ.activeFocus ? Theme.accent : Theme.bordTouche
                                        TextInput {
                                            id: champ
                                            anchors.fill: parent
                                            horizontalAlignment: TextInput.AlignHCenter
                                            verticalAlignment: TextInput.AlignVCenter
                                            clip: true
                                            maximumLength: 8
                                            validator: RegularExpressionValidator { regularExpression: /\d{0,5}([.,]\d{0,2})?/ }
                                            color: Theme.retro ? Theme.encreAfficheur : Theme.texte
                                            selectionColor: Theme.accent
                                            font.family: Theme.retro ? Theme.policeAfficheur : Theme.police
                                            font.pixelSize: Theme.retro ? 24 : 15
                                            onTextEdited: fen.regler(ligne.s.cle, text)
                                            onActiveFocusChanged: activeFocus ? selectAll() : fen.valider()
                                            Keys.onReturnPressed: { fen.valider(); focus = false; }
                                            Keys.onEnterPressed: { fen.valider(); focus = false; }
                                            Binding { target: champ; property: "text"; value: fen.lu(ligne.s); when: !champ.activeFocus }
                                        }
                                        Text { anchors.centerIn: parent; visible: champ.text === "" && !champ.activeFocus; text: "?"; color: Theme.retro ? Theme.encreAfficheur : Theme.discret; opacity: 0.6; font.family: Theme.retro ? Theme.policeAfficheur : Theme.police; font.pixelSize: Theme.retro ? 24 : 15 }
                                    }
                                    Bouton { texte: "+"; implicitWidth: 30; implicitHeight: 30; onClic: { const v = fen.lu(ligne.s); fen.regler(ligne.s.cle, v === "" && ligne.s.dernier ? String(ligne.s.dernier.num) : String(Math.floor(Number(v.replace(",", ".")) || 0) + 1)); } }
                                }
                                Column {
                                    Layout.preferredWidth: 150
                                    Layout.maximumWidth: 150
                                    Text { text: ligne.s.dernier ? String(ligne.s.dernier.num) : "—"; color: Theme.encreModule; font.family: Theme.policeDonnees; font.pixelSize: 14; font.weight: Font.Medium }
                                    Text { width: 150; elide: Text.ElideRight; text: ligne.s.introuvable ? Langue.t("introuvable") : (ligne.s.dernier ? ligne.s.dernier.site || "" : ""); color: ligne.s.introuvable ? Theme.alerte : Theme.paleModule; font.family: Theme.policeDonnees; font.pixelSize: 11 }
                                }
                                Item {
                                    Layout.preferredWidth: 96
                                    Layout.fillHeight: true
                                    Bouton { visible: ligne.s.reste > 0; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                        texte: ligne.s.reste + Langue.t(" à lire"); plein: true; implicitHeight: 32; onClic: { fen.valider(); fen.donnees.action(["suivant", ligne.s.cle]); } }
                                    Text { visible: ligne.s.reste === 0; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                        text: ligne.s.introuvable || !ligne.s.dernier ? "" : (ligne.s.lu === null ? Langue.t("à renseigner") : Langue.t("à jour")); color: Theme.paleModule; font.family: Theme.police; font.pixelSize: 12 }
                                }
                            }
                        }
                    }
                    Text {
                        visible: fen.lignes.length === 0
                        Layout.fillWidth: true
                        Layout.bottomMargin: 14
                        text: Langue.t("Aucune série pour l'instant. Écris un titre si elle passe sur la page d'accueil de Scan-Manga, sinon colle le lien de sa page.")
                        wrapMode: Text.WordWrap
                        color: Theme.paleModule
                        font.family: Theme.police
                        font.pixelSize: 13
                    }
                    Trait { Layout.bottomMargin: 14 }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        ChampWeb { id: nouvelle; objectName: "nouvelleSerie"; Layout.fillWidth: true; indication: Langue.t("Titre, ou lien de la page de la série"); onAccepted: bAjout.clic() }
                        Bouton { id: bAjout; texte: Langue.t("Ajouter"); actif: !ajout.enCours; onClic: if (nouvelle.text.trim() !== "") ajout.faire(["suivre", nouvelle.text.trim()], () => nouvelle.text = "") }
                        Bouton { texte: fen.donnees.enCours ? Langue.t("Vérification…") : Langue.t("Vérifier maintenant"); actif: !fen.donnees.enCours; onClic: fen.donnees.verifier() }
                    }
                    Text {
                        visible: text !== ""
                        Layout.fillWidth: true
                        Layout.topMargin: 9
                        wrapMode: Text.WordWrap
                        text: fen.message !== "" ? fen.message : (fen.donnees.erreur !== "" ? Langue.t("Dernière vérification ratée : ") + fen.donnees.erreur : "")
                        color: fen.erreur || fen.message === "" ? Theme.alerte : Theme.paleModule
                        font.family: Theme.police
                        font.pixelSize: 12
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 12
                        spacing: 10
                        Interrupteur { actif: fen.donnees.reglages.notifier !== false; onBascule: v => fen.donnees.action(["notifier", v ? "oui" : "non"]) }
                        Text { Layout.fillWidth: true; text: Langue.t("Notification à chaque sortie"); color: Theme.encreModule; font.family: Theme.police; font.pixelSize: 13 }
                        Bouton { visible: fen.donnees.nouveaux > 0; texte: Langue.t("Tout marquer lu"); onClic: fen.donnees.action(["tout-lu"]) }
                        Bouton { texte: Langue.t("Ranger le bureau"); onClic: { fen.fermer(); Bureau.ranger = true; } }
                    }
                }
            }
            // ================= Une série =================
            Cadre {
                visible: fen.serie !== null
                width: 360
                height: Math.min(fen.height - 100, colS.implicitHeight + 44)
                ColumnLayout {
                    id: colS
                    x: 24
                    y: 20
                    width: parent.width - 48
                    spacing: 9
                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: fen.serie ? fen.serie.nom : ""; color: Theme.encreModule; font.family: Theme.police; font.pixelSize: 16; font.weight: Font.DemiBold }
                    Titre { libelle: Langue.t("Sources"); Layout.topMargin: 6 }
                    Text { visible: !!fen.serie && fen.serie.sources.length === 0; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: Langue.t("Reconnue par son titre sur la page d'accueil de Scan-Manga."); color: Theme.paleModule; font.family: Theme.police; font.pixelSize: 12 }
                    Repeater {
                        model: fen.serie ? fen.serie.sources : []
                        delegate: Rectangle {
                            id: src
                            required property var modelData
                            readonly property bool premiere: !!fen.serie && fen.serie.premier === modelData.url && fen.serie.sources.length > 1
                            Layout.fillWidth: true
                            implicitHeight: colSrc.implicitHeight + 16
                            radius: 9
                            color: Theme.fondCreux
                            RowLayout {
                                anchors { fill: parent; leftMargin: 12; rightMargin: 6 }
                                spacing: 9
                                Rectangle { width: 8; height: 8; radius: 4; color: src.modelData.erreur ? Theme.alerte : (src.premiere ? Theme.accent : Theme.ledEteinte) }
                                Column {
                                    id: colSrc
                                    Layout.fillWidth: true
                                    Text { width: parent.width; elide: Text.ElideRight; text: String(src.modelData.url).replace(/^https?:\/\/(www\.)?/, "").split("/")[0] + (src.modelData.dernier ? "  ·  " + src.modelData.dernier : ""); color: Theme.encreModule; font.family: Theme.police; font.pixelSize: 13 }
                                    Text { visible: text !== ""; width: parent.width; elide: Text.ElideRight; text: src.modelData.erreur || (src.premiere ? Langue.t("sorti ici en premier") : ""); color: src.modelData.erreur ? Theme.alerte : Theme.paleModule; font.family: Theme.police; font.pixelSize: 11 }
                                }
                                Bouton { visible: src.modelData.fixe; icone: "fermer"; onClic: fen.donnees.action(["sans-source", fen.serie.cle, src.modelData.url]) }
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        ChampWeb { id: autre; Layout.fillWidth: true; indication: Langue.t("Lien d'une autre source"); onAccepted: bSource.clic() }
                        Bouton { id: bSource; texte: Langue.t("Tester"); actif: !ajout.enCours; onClic: if (autre.text.trim() !== "") ajout.faire(["source", fen.serie.cle, autre.text.trim()], () => autre.text = "") }
                    }
                    Titre { libelle: Langue.t("Déjà lus"); Layout.topMargin: 8 }
                    ListView {
                        id: lus
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(5, count) * 30
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: fen.serie ? fen.donnees.historique.filter(x => x.cle === fen.serie.cle) : []
                        delegate: Item {
                            id: vu
                            required property var modelData
                            width: lus.width
                            height: 30
                            Text { anchors.verticalCenter: parent.verticalCenter; text: "↗  " + vu.modelData.chapitre; color: zoneV.containsMouse ? Theme.accentTexte : Theme.encreModule; font.family: Theme.policeDonnees; font.pixelSize: 12 }
                            Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                text: new Date(vu.modelData.lu * 1000).toLocaleDateString(Qt.locale(Langue.locale), "d MMM"); color: Theme.paleModule; font.family: Theme.policeDonnees; font.pixelSize: 11 }
                            MouseArea { id: zoneV; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: fen.donnees.lire(vu.modelData.id) }
                        }
                    }
                    Text { visible: lus.count === 0; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: Langue.t("Un chapitre ouvert d'ici y est noté, avec son lien."); color: Theme.paleModule; font.family: Theme.police; font.pixelSize: 12 }
                    Bouton {
                        id: confirme
                        property bool arme: false
                        Layout.topMargin: 6
                        texte: arme ? Langue.t("Vraiment ? Clique encore") : Langue.t("Ne plus suivre")
                        onClic: {
                            if (!arme) { arme = true; return; }
                            arme = false;
                            const c = fen.serie.cle;
                            fen.choisie = "";
                            fen.donnees.action(["retirer", c]);
                        }
                    }
                }
            }
        }
    }
}
