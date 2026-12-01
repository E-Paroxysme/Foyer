// Géré par Foyer. Toutes les applications installées, en grille, avec un filtre.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: applis
    property bool actif: false
    signal lancer(var entree)
    signal fermer

    readonly property var liste: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && e.name)
        .filter(e => filtre.text.trim() === "" || normaliser(e.name + " " + (e.genericName || "") + " " + (e.keywords || []).join(" ")).includes(normaliser(filtre.text)))
        .sort((a, b) => a.name.localeCompare(b.name, "fr"))

    function normaliser(t) {
        return String(t || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
    }
    // --- Désinstallation (clic droit sur une application) ------------------------
    property var aRetirer: null          // entrée choisie
    property var infoRetrait: null       // réponse de « foyer-reglages desinstaller … verifier »
    property string etatRetrait: ""      // verif, pret, encours, fini, erreur
    property string messageRetrait: ""
    readonly property string reglages: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-reglages"

    function demanderRetrait(entree) {
        aRetirer = entree;
        infoRetrait = null;
        etatRetrait = "verif";
        messageRetrait = "";
        verification.running = false;
        verification.command = [reglages, "desinstaller", entree.id, "verifier"];
        verification.running = true;
    }
    function annulerRetrait() {
        aRetirer = null;
        etatRetrait = "";
    }
    Process {
        id: verification
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    applis.infoRetrait = JSON.parse(text);
                    applis.etatRetrait = applis.infoRetrait.possible ? "pret" : "erreur";
                    applis.messageRetrait = applis.infoRetrait.possible ? applis.infoRetrait.detail : applis.infoRetrait.raison;
                } catch (e) {
                    applis.etatRetrait = "erreur";
                    applis.messageRetrait = Langue.t("Impossible de savoir comment cette application a été installée.");
                }
            }
        }
    }
    Process {
        id: retrait
        stderr: StdioCollector { id: erreurRetrait }
        onExited: code => {
            applis.etatRetrait = code === 0 ? "fini" : "erreur";
            applis.messageRetrait = code === 0 ? "« " + applis.aRetirer.name + Langue.t(" » est désinstallée.") : (erreurRetrait.text.trim() || Langue.t("La désinstallation n'a pas abouti."));
        }
    }
    function confirmerRetrait() {
        etatRetrait = "encours";
        messageRetrait = Langue.t("Désinstallation en cours…");
        retrait.running = false;
        retrait.command = [reglages, "desinstaller", aRetirer.id];
        retrait.running = true;
    }

    function ouvrir() {
        annulerRetrait();
        filtre.text = "";
        grille.positionViewAtBeginning();
        filtre.forceActiveFocus();
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Bouton {
                glyphe: "‹"
                rond: true
                onClic: applis.fermer()
            }
            Text {
                text: Langue.t("Applications")
                color: Theme.texte
                font.family: Theme.police
                font.pixelSize: 22
                font.weight: Font.DemiBold
            }
            Text {
                text: applis.liste.length + (applis.liste.length > 1 ? Langue.t(" applications") : Langue.t(" application"))
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 13
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: 220
                implicitHeight: 36
                radius: 12
                color: Qt.rgba(0, 0, 0, 0.2)
                border.width: 1
                border.color: filtre.activeFocus ? Theme.accent : Theme.trait
                TextField {
                    id: filtre
                    anchors.fill: parent
                    background: null
                    placeholderText: Langue.t("Filtrer…")
                    placeholderTextColor: Theme.discret
                    color: Theme.texte
                    font.family: Theme.police
                    font.pixelSize: 14
                    Keys.onEscapePressed: applis.aRetirer ? applis.annulerRetrait() : applis.fermer()
                    Keys.onReturnPressed: if (applis.liste.length > 0) applis.lancer(applis.liste[0])
                    Keys.onEnterPressed: if (applis.liste.length > 0) applis.lancer(applis.liste[0])
                }
            }
        }

        GridView {
            id: grille
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: Math.floor(width / 6)
            cellHeight: 104
            boundsBehavior: Flickable.StopAtBounds
            model: applis.actif ? applis.liste : []
            ScrollBar.vertical: ScrollBar { policy: grille.contentHeight > grille.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
            delegate: Item {
                id: case_
                required property var modelData
                width: grille.cellWidth
                height: grille.cellHeight
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: Theme.arrondiCarte
                    color: zone.containsMouse ? Theme.carteChoisie : "transparent"
                    border.width: zone.containsMouse ? 1 : 0
                    border.color: Theme.trait
                }
                Column {
                    anchors.centerIn: parent
                    spacing: 8
                    Item {
                        width: 44
                        height: 44
                        anchors.horizontalCenter: parent.horizontalCenter
                        Image {
                            id: image
                            anchors.fill: parent
                            source: Quickshell.iconPath(case_.modelData.icon || "", true)
                            sourceSize.width: 44
                            sourceSize.height: 44
                            asynchronous: true
                        }
                        // Pas d'icône trouvée : initiale dans un rond aux couleurs du thème
                        Rectangle {
                            anchors.fill: parent
                            visible: image.status !== Image.Ready
                            radius: 12
                            color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                            Text {
                                anchors.centerIn: parent
                                text: (case_.modelData.name || "?").charAt(0).toUpperCase()
                                color: Theme.accentClair
                                font.family: Theme.police
                                font.pixelSize: 20
                                font.weight: Font.Bold
                            }
                        }
                    }
                    Text {
                        width: grille.cellWidth - 14
                        horizontalAlignment: Text.AlignHCenter
                        text: case_.modelData.name
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                }
                MouseArea {
                    id: zone
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            applis.demanderRetrait(case_.modelData);
                        else
                            applis.lancer(case_.modelData);
                    }
                }
            }
        }
            // Bandeau de désinstallation
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 52
            radius: 14
            color: Qt.rgba(0, 0, 0, 0.22)
            border.width: 1
            border.color: applis.etatRetrait === "erreur" ? Theme.accent : Theme.trait
            visible: applis.aRetirer !== null
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 8
                spacing: 10
                Column {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        width: parent.width
                        text: applis.aRetirer ? (applis.etatRetrait === "fini" ? Langue.t("C'est fait") : "« " + applis.aRetirer.name + " »") : ""
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: applis.etatRetrait === "verif" ? Langue.t("Vérification…") : applis.messageRetrait
                        color: Theme.discret
                        font.family: Theme.police
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }
                Bouton {
                    texte: applis.etatRetrait === "fini" || applis.etatRetrait === "erreur" ? Langue.t("Fermer") : Langue.t("Annuler")
                    actif: applis.etatRetrait !== "encours"
                    onClic: applis.annulerRetrait()
                }
                // Épingler au hub : l'appli devient une touche de l'accueil
                Bouton {
                    visible: applis.etatRetrait !== "fini" && applis.etatRetrait !== "encours"
                    texte: Langue.t("Épingler au hub")
                    onClic: {
                        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-epingler", "app", applis.aRetirer.id]);
                        applis.annulerRetrait();
                    }
                }
                Bouton {
                    visible: applis.etatRetrait === "pret" || applis.etatRetrait === "encours"
                    texte: Langue.t("Désinstaller")
                    plein: true
                    actif: applis.etatRetrait === "pret"
                    onClic: applis.confirmerRetrait()
                }
            }
        }
        Text {
            visible: applis.aRetirer === null
            text: Langue.t("Clic droit sur une application pour l'épingler au hub ou la désinstaller.")
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 12
        }
    }
}
