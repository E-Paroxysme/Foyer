// Géré par Foyer. Ctrl + Alt + Suppr : écran plein avec verrouiller, se
// déconnecter, veille, redémarrer, éteindre, et le gestionnaire de tâches
// (vumètres + applications qui consomment, avec « Arrêter »).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: securite
    property bool ouvert: false
    property string vue: "menu"               // menu | taches
    property var sondes: ({ cpu: 0, gpu: 0, mem: 0, memUtilisee: 0, memTotale: 1, temp: null, tempGpu: null })
    property var applis: []
    property string choisie: ""
    property string confirmer: ""             // action à confirmer (redémarrer, éteindre…)
    property string origine: ""               // « hub » : Retour rouvre le hub
    property bool depuisMenu: false           // gestionnaire ouvert depuis le menu
    property date maintenant: new Date()
    readonly property string home: Quickshell.env("HOME")
    // Couleurs du gestionnaire : celles d'Atelier en rétro, du thème sinon
    readonly property color cFond: Theme.retro ? Theme.coque : Theme.panneau
    readonly property color cBord: Theme.bordTouche
    readonly property color cEncre: Theme.encreModule
    readonly property color cEtiquette: Theme.paleModule
    readonly property color cCreux: Theme.fondCreux

    visible: ouvert
    color: "transparent"
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    WlrLayershell.namespace: "foyer-securite"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function montrer(v, depuis) {
        vue = v || "menu";
        origine = depuis || "";
        depuisMenu = false;
        confirmer = "";
        maintenant = new Date();
        ouvert = true;
        Sons.jouer("ouverture");
        Qt.callLater(() => fond.forceActiveFocus());
        if (vue === "taches")
            lireApplis.lancer();
    }
    // Retour du gestionnaire : vers le menu s'il vient de là, sinon on ferme
    // (et on rouvre le hub s'il vient des vumètres).
    function retour() {
        if (vue === "taches" && depuisMenu) {
            vue = "menu";
            return;
        }
        ouvert = false;
        if (origine === "hub")
            Quickshell.execDetached(["qs", "-c", "foyer", "ipc", "call", "hub", "ouvrir"]);
    }
    function action(nom) {
        const commandes = {
            verrouiller: ["loginctl", "lock-session"],
            deconnecter: ["uwsm", "stop"],
            veille: ["systemctl", "suspend"],
            redemarrer: ["systemctl", "reboot"],
            eteindre: ["systemctl", "poweroff"]
        };
        if ((nom === "deconnecter" || nom === "redemarrer" || nom === "eteindre") && confirmer !== nom) {
            confirmer = nom;
            return;
        }
        ouvert = false;
        Quickshell.execDetached(commandes[nom]);
    }

    // Mesures (vumètres) et liste des applications, seulement à l'écran
    Process {
        running: securite.ouvert && securite.vue === "taches"
        command: [securite.home + "/.local/share/foyer/bin/foyer-sondes"]
        stdout: SplitParser {
            onRead: data => {
                try {
                    securite.sondes = JSON.parse(data);
                } catch (e) {}
            }
        }
    }
    Commande {
        id: lireApplis
        nom: "applications ouvertes"
        format: "texte"
        commande: [securite.home + "/.local/share/foyer/bin/foyer-sondes", "processus"]
        onResultat: text => {
                try {
                    securite.applis = JSON.parse(text);
                } catch (e) {}
            }
    }
    Timer {
        interval: 2000
        repeat: true
        running: securite.ouvert && securite.vue === "taches"
        onTriggered: lireApplis.lancer()
    }
    Timer {
        interval: 1000
        repeat: true
        running: securite.ouvert
        onTriggered: securite.maintenant = new Date()
    }
    Process {
        id: arret
    }
    function arreter() {
        const a = applis.find(x => x.nom === choisie);
        if (!a)
            return;
        // Arrêt poli, puis forcé si l'application ne répond plus.
        arret.command = ["sh", "-c", "kill -TERM $@ 2>/dev/null; sleep 3; kill -KILL $@ 2>/dev/null; true", "_"].concat(a.pids.map(String));
        arret.running = true;
        applis = applis.filter(x => x.nom !== choisie);
        choisie = "";
    }

    function octets(n) {
        return n >= 1073741824 ? (n / 1073741824).toFixed(1).replace(".", ",") + Langue.t(" Go") : Math.round(n / 1048576) + Langue.t(" Mo");
    }

    Rectangle {
        id: fond
        anchors.fill: parent
        color: Qt.rgba(0.07, 0.065, 0.06, 0.88)
        focus: true
        Keys.onEscapePressed: {
            if (securite.vue === "taches")
                securite.retour();
            else
                securite.ouvert = false;
        }
        MouseArea {
            anchors.fill: parent
            onClicked: securite.ouvert = false
        }

        // ===================== Menu =====================
        Rectangle {
            visible: securite.vue === "menu"
            anchors.centerIn: parent
            width: Math.min(560, parent.width - 48)
            height: colMenu.implicitHeight + 64
            radius: 22
            color: Theme.toucheSombre
            border.width: 1
            border.color: Theme.toucheSombreBord
            MouseArea {
                anchors.fill: parent
            }
            ColumnLayout {
                id: colMenu
                x: 34
                y: 32
                width: parent.width - 68
                spacing: 22
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: Qt.formatDateTime(securite.maintenant, "HH:mm")
                        color: Theme.surSombre
                        font.family: Theme.policeMono
                        font.pixelSize: 56
                        font.weight: Font.Medium
                        font.letterSpacing: -3
                    }
                    Item { Layout.fillWidth: true }
                    ColumnLayout {
                        spacing: 4
                        Text {
                            Layout.alignment: Qt.AlignRight
                            text: (Quickshell.env("USER") || "").toUpperCase()
                            color: Theme.paleSurSombre
                            font.family: Theme.policeMono
                            font.pixelSize: 11
                            font.letterSpacing: 2
                        }
                        Text {
                            Layout.alignment: Qt.AlignRight
                            text: "FOYER"
                            color: Theme.paleSurSombre
                            font.family: Theme.policeMono
                            font.pixelSize: 11
                            font.letterSpacing: 2
                        }
                    }
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 12
                    Repeater {
                        model: [
                            { id: "verrouiller", nom: Langue.t("VERROUILLER"), trace: "M6 11h12v9H6zM8.5 11V8a3.5 3.5 0 0 1 7 0v3", touche: "SUPER+L" },
                            { id: "deconnecter", nom: Langue.t("SE DÉCONNECTER"), trace: "M10 4H5v16h5M14 8l4 4-4 4M18 12H9", touche: "" },
                            { id: "veille", nom: Langue.t("VEILLE"), trace: "M20 14.5A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5z", touche: "" },
                            { id: "redemarrer", nom: Langue.t("REDÉMARRER"), trace: "M4 12a8 8 0 1 0 2.4-5.7M4 4v4h4", touche: "" },
                            { id: "eteindre", nom: Langue.t("ÉTEINDRE"), trace: "M12 3v8M7 6.3a7 7 0 1 0 10 0", touche: "" },
                            { id: "taches", nom: Langue.t("GESTIONNAIRE DE TÂCHES"), trace: "M5 4v16M12 4v16M19 4v16M3 15h4M10 8h4M17 13h4", touche: "" }
                        ]
                        delegate: Touche {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 64
                            arrondi: 12
                            accent: modelData.id === "eteindre"
                            texte: securite.confirmer === modelData.id ? Langue.t("CONFIRMER ?") : modelData.nom
                            trace: modelData.trace
                            tailleIcone: 18
                            led: securite.confirmer === modelData.id
                            allumee: led
                            onClic: {
                                if (modelData.id === "taches") {
                                    securite.depuisMenu = true;
                                    securite.vue = "taches";
                                    lireApplis.lancer();
                                } else
                                    securite.action(modelData.id);
                            }
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: securite.confirmer ? Langue.t("Appuie encore pour confirmer · Échap pour revenir") : Langue.t("Échap pour revenir · fenêtre bloquée : Super + Ctrl + Q la ferme de force")
                    color: Theme.paleSurSombre
                    font.family: Theme.policeMono
                    font.pixelSize: 10
                    font.letterSpacing: 1
                    wrapMode: Text.WordWrap
                }
            }
        }

        // ===================== Gestionnaire de tâches =====================
        Rectangle {
            visible: securite.vue === "taches"
            anchors.centerIn: parent
            width: Math.min(760, parent.width - 48)
            height: Math.min(colTaches.implicitHeight + 40, parent.height - 48)
            radius: 22
            color: securite.cFond
            border.width: 1
            border.color: securite.cBord
            clip: true
            MouseArea {
                anchors.fill: parent
            }
            ColumnLayout {
                id: colTaches
                x: 20
                y: 20
                width: parent.width - 40
                spacing: 14
                EnteteVue {
                    Layout.fillWidth: true
                    titre: Langue.t("GESTIONNAIRE DE TÂCHES")
                    detail: securite.applis.length + Langue.t(" APPLIS")
                    couleurTitre: securite.cEncre
                    couleurDetail: securite.cEtiquette
                    onRetour: securite.retour()
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    Repeater {
                        // Modèle fixe : une liste recalculée à chaque mesure recréait les deux
                        // vumètres chaque seconde, et l'aiguille sautait sans glisser.
                        model: ["cpu", "gpu"]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool cpu: modelData === "cpu"
                            readonly property var temperature: cpu ? securite.sondes.temp : securite.sondes.tempGpu
                            readonly property var mesure: ({ nom: cpu ? "CPU" : "GPU", valeur: cpu ? securite.sondes.cpu : securite.sondes.gpu,
                                detail: temperature !== null && temperature !== undefined ? temperature + " °C" : "" })
                            Layout.fillWidth: true
                            implicitHeight: vuTache.implicitHeight + 20
                            radius: 14
                            color: Theme.module
                            border.width: 1
                            border.color: Theme.moduleBord
                            Vumetre {
                                id: vuTache
                                x: 10
                                y: 10
                                width: parent.width - 20
                                nom: parent.mesure.nom
                                valeur: parent.mesure.valeur
                                detail: parent.mesure.detail
                            }
                        }
                    }
                    Rectangle {
                        Layout.preferredWidth: 130
                        Layout.fillHeight: true
                        radius: 14
                        color: Theme.module
                        border.width: 1
                        border.color: Theme.moduleBord
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 6
                            Text { text: Langue.t("MÉMOIRE"); color: Theme.etiquette; font.family: Theme.policeMono; font.pixelSize: 10; font.letterSpacing: 2 }
                            Bargraphe {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                vertical: true
                                sombre: false
                                segments: 10
                                seuilRouge: 0.8
                                valeur: securite.sondes.mem / 100
                            }
                            Text {
                                text: securite.octets(securite.sondes.memUtilisee) + " / " + Math.round(securite.sondes.memTotale / 1073741824) + Langue.t(" Go")
                                color: Theme.encre
                                font.family: Theme.policeMono
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    Text { Layout.fillWidth: true; text: Langue.t("APPLICATION"); color: securite.cEtiquette; font.family: Theme.policeMono; font.pixelSize: 10; font.letterSpacing: 1.5 }
                    Text { Layout.preferredWidth: 130; text: Langue.t("PROCESSEUR"); color: securite.cEtiquette; font.family: Theme.policeMono; font.pixelSize: 10; font.letterSpacing: 1.5 }
                    Text { Layout.preferredWidth: 90; text: Langue.t("MÉMOIRE"); color: securite.cEtiquette; font.family: Theme.policeMono; font.pixelSize: 10; font.letterSpacing: 1.5 }
                }
                ListView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(contentHeight, 300)
                    clip: true
                    spacing: 4
                    model: securite.applis
                    delegate: Rectangle {
                        id: ligneAppli
                        required property var modelData
                        readonly property bool choisie: securite.choisie === modelData.nom
                        width: ListView.view.width
                        height: 40
                        radius: 10
                        color: choisie ? (Theme.retro ? Theme.toucheHaut : Theme.voile(0.12)) : (zoneAppli.containsMouse ? securite.cCreux : "transparent")
                        border.width: choisie ? 1.5 : 0
                        border.color: Theme.accent
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 10
                            Rectangle {
                                Layout.preferredWidth: 24
                                Layout.preferredHeight: 24
                                radius: 6
                                color: securite.cCreux
                                Text {
                                    anchors.centerIn: parent
                                    text: ligneAppli.modelData.nom.charAt(0).toUpperCase()
                                    color: securite.cEncre
                                    font.family: Theme.policeMono
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: ligneAppli.modelData.nom
                                color: securite.cEncre
                                font.family: Theme.police
                                font.pixelSize: 13
                                elide: Text.ElideRight
                            }
                            Row {
                                Layout.preferredWidth: 130
                                spacing: 8
                                Bargraphe {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 60
                                    height: 10
                                    segments: 8
                                    sombre: !Theme.retro
                                    seuilRouge: 0.6
                                    valeur: Math.min(1, ligneAppli.modelData.cpu / 50)
                                }
                                Text {
                                    text: String(ligneAppli.modelData.cpu).replace(".", ",") + " %"
                                    color: securite.cEncre
                                    font.family: Theme.policeMono
                                    font.pixelSize: 11
                                }
                            }
                            Text {
                                Layout.preferredWidth: 90
                                text: securite.octets(ligneAppli.modelData.ram)
                                color: securite.cEncre
                                font.family: Theme.policeMono
                                font.pixelSize: 11
                            }
                        }
                        MouseArea {
                            id: zoneAppli
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: securite.choisie = ligneAppli.modelData.nom
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text {
                        Layout.fillWidth: true
                        text: securite.choisie ? "« " + securite.choisie + Langue.t(" » : « Arrêter » la ferme, même si elle ne répond plus.") : Langue.t("Choisis une application dans la liste.")
                        color: securite.cEtiquette
                        font.family: Theme.police
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                    Touche {
                        implicitHeight: 40
                        texte: Langue.t("■ ARRÊTER")
                        accent: securite.choisie !== ""
                        actif: securite.choisie !== ""
                        onClic: securite.arreter()
                    }
                }
            }
        }
    }
}
