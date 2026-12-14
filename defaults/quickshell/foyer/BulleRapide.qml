// Géré par Foyer. Bulle des réglages rapides (Wi-Fi, Bluetooth), ouverte d'un
// clic sur la touche du module. En haut, l'interrupteur ; dessous, les réseaux
// disponibles ou les appareils appairés, pour choisir sans passer par Réglages.
// Wi-Fi coupé : l'interrupteur seul, la liste arrive quand on l'allume.
// Mode avion : la bulle le dit et propose de le couper.
// Échap ou clic ailleurs : la bulle se ferme.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: bulle
    required property var hub
    anchors.fill: parent
    visible: false
    z: 40

    property string sorte: "wifi"            // "wifi" ou "bt"
    property bool avion: false
    property bool actif: false
    property bool cherche: false             // recherche en cours (balayage)
    property var liste: []                   // réseaux ou appareils
    property string ouvertMdp: ""            // réseau protégé dont on tape le mot de passe
    property string enCours: ""              // réseau / appareil en cours de connexion
    property string erreur: ""
    readonly property string outil: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-reglages"
    signal change                            // l'état a changé : le module se relit

    function montrer(s, source, etat) {
        sorte = s;
        actif = s === "wifi" ? !!etat.wifi.actif : !!etat.bt.actif;
        avion = !!etat.avion;
        liste = s === "wifi" ? (memoWifi || []) : (memoBt || []);
        ouvertMdp = ""; erreur = ""; enCours = "";
        // Accrochée sous la touche ; au-dessus si elle sortirait du hub (voir carte.y)
        const p = source.mapToItem(bulle, 0, 0);
        ancreX = p.x;
        ancreY = p.y;
        ancreH = source.height;
        visible = true;
        carte.forceActiveFocus();
        if (actif && !avion) lire();
    }
    function fermer() {
        visible = false;
    }
    property real ancreX: 0
    property real ancreY: 0
    property real ancreH: 0
    property var memoWifi: null
    property var memoBt: null
    function lire() {
        cherche = true;
        lecture.lancer([sorte === "wifi" ? "wifi" : "bt"]);
    }
    function basculer(v) {
        actif = v;
        if (!v) liste = [];
        agir([sorte === "wifi" ? "wifi" : "bt", v ? "on" : "off"], v, "");
    }
    function quitterAvion() {
        avion = false;
        actif = true;
        agir(["avion", "0"], true, "");
    }
    function choisir(e) {
        erreur = "";
        if (sorte === "wifi") {
            if (e.connecte) return;
            if (e.protege && !e.connu) { ouvertMdp = e.nom; return; }
            connecter(e.nom, "");
        } else {
            enCours = e.mac;
            agir(["bt-action", e.connecte ? "deconnecter" : "connecter", e.mac], true, "");
        }
    }
    function connecter(nom, mdp) {
        enCours = nom;
        agir(["wifi-connecter", nom], true, mdp);
    }

    function agir(args, relire, entree) {
        action.apres = relire ? "lire" : "";
        action.entree = entree;
        action.lancer(args);
    }

    Commande {
        id: lecture
        nom: "bulle réseaux / appareils"
        commande: [bulle.outil]
        delai: 25000
        onResultat: r => {
            bulle.cherche = false;
            if (bulle.sorte === "wifi") {
                bulle.memoWifi = r.reseaux;
                bulle.liste = r.reseaux;
            } else {
                // Seulement les appareils appairés : l'appairage reste dans Réglages
                bulle.memoBt = r.appareils.filter(a => a.appaire);
                bulle.liste = bulle.memoBt;
            }
            bulle.actif = r.actif;
        }
        onEchec: bulle.cherche = false
    }
    // Actions (connecter, basculer) : l'échec est montré dans la bulle, pas au journal
    Commande {
        id: action
        property string apres: ""
        nom: "bulle (action)"
        silencieux: true
        format: "texte"
        delai: 50000
        commande: [bulle.outil]
        onFinie: code => {
            const nom = bulle.enCours;
            bulle.enCours = "";
            if (code !== 0 && nom !== "")
                bulle.erreur = bulle.sorte === "wifi" ? Langue.t("Connexion à « ") + nom + Langue.t(" » impossible : mot de passe ?") : Langue.t("L'appareil ne répond pas : est-il allumé et à portée ?");
            else if (code === 0)
                bulle.ouvertMdp = "";
            action.entree = "";
            bulle.change();
            if (apres === "lire" && bulle.visible) bulle.lire();
        }
    }

    // Clic hors de la bulle : fermer
    MouseArea {
        anchors.fill: parent
        onClicked: bulle.fermer()
    }

    Rectangle {
        id: carte
        width: 320
        readonly property real hauteurMax: 420
        height: Math.min(hauteurMax, col.implicitHeight + 24)
        x: Math.max(12, Math.min(bulle.ancreX, bulle.width - width - 12))
        // Sous la touche si la bulle tient en dessous, sinon au-dessus
        y: bulle.ancreY + bulle.ancreH + 8 + height <= bulle.height - 12
           ? bulle.ancreY + bulle.ancreH + 8
           : Math.max(12, bulle.ancreY - height - 8)
        radius: Theme.retro ? 14 : 18
        color: Theme.retro ? Theme.toucheHaut : Qt.rgba(Theme.panneau.r, Theme.panneau.g, Theme.panneau.b, 0.98)
        border.width: 1
        border.color: Theme.bordTouche
        // Les clics dans la bulle ne la ferment pas
        MouseArea { anchors.fill: parent }
        focus: bulle.visible
        Keys.onEscapePressed: bulle.fermer()

        ColumnLayout {
            id: col
            x: 12
            y: 12
            width: parent.width - 24
            spacing: 6

            // En-tête : icône, nom, interrupteur
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                spacing: 10
                Icone {
                    trace: bulle.sorte === "wifi" ? "M2 9a15 15 0 0 1 20 0M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M12 19.5h.01" : "M7 7l10 10-5 5V2l5 5L7 17"
                    taille: 18
                    couleur: Theme.encreModule
                }
                Text {
                    Layout.fillWidth: true
                    text: bulle.sorte === "wifi" ? Langue.t("Wi-Fi") : Langue.t("Bluetooth")
                    color: Theme.encreModule
                    font.family: Theme.retro ? Theme.policeMono : Theme.police
                    font.pixelSize: Theme.retro ? 12 : 15
                    font.weight: Font.DemiBold
                    font.letterSpacing: Theme.retro ? 1.5 : 0
                    font.capitalization: Theme.retro ? Font.AllUppercase : Font.MixedCase
                }
                Interrupteur {
                    visible: !bulle.avion
                    actif: bulle.actif
                    onBascule: v => bulle.basculer(v)
                }
            }
            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.trait; opacity: 0.6 }

            // Mode avion
            ColumnLayout {
                visible: bulle.avion
                Layout.fillWidth: true
                Layout.margins: 4
                spacing: 8
                Text {
                    Layout.fillWidth: true
                    text: Langue.t("Mode avion activé : toutes les radios sont coupées.")
                    color: Theme.encreModule; font.family: Theme.police; font.pixelSize: 13
                    wrapMode: Text.Wrap
                }
                Bouton {
                    texte: Langue.t("Désactiver le mode avion")
                    onClic: bulle.quitterAvion()
                }
            }
            // Coupé
            Text {
                visible: !bulle.avion && !bulle.actif
                Layout.fillWidth: true
                Layout.margins: 4
                text: bulle.sorte === "wifi" ? Langue.t("Wi-Fi coupé. Allume-le pour voir les réseaux.") : Langue.t("Bluetooth coupé. Allume-le pour voir tes appareils.")
                color: Theme.paleModule; font.family: Theme.police; font.pixelSize: 13
                wrapMode: Text.Wrap
            }
            // Recherche en cours / liste vide
            Text {
                visible: !bulle.avion && bulle.actif && (bulle.cherche || bulle.liste.length === 0)
                Layout.fillWidth: true
                Layout.margins: 4
                text: bulle.cherche ? (bulle.sorte === "wifi" ? Langue.t("Recherche des réseaux…") : Langue.t("Lecture des appareils…"))
                      : (bulle.sorte === "wifi" ? Langue.t("Aucun réseau trouvé.") : Langue.t("Aucun appareil appairé. L'appairage se fait dans Réglages."))
                color: Theme.paleModule; font.family: Theme.police; font.pixelSize: 12
                wrapMode: Text.Wrap
            }

            // Liste : réseaux ou appareils
            ListView {
                visible: !bulle.avion && bulle.actif && bulle.liste.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, 260)
                clip: true
                spacing: 2
                model: bulle.liste
                boundsBehavior: Flickable.StopAtBounds
                delegate: ColumnLayout {
                    id: ligne
                    required property var modelData
                    width: ListView.view.width
                    spacing: 4
                    readonly property bool occupe: bulle.enCours !== "" && (bulle.enCours === modelData.nom || bulle.enCours === modelData.mac)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        radius: 10
                        color: zoneLigne.containsMouse ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14) : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 10
                            // Wi-Fi : force du signal en 4 barres ; Bluetooth : point d'état
                            Row {
                                visible: bulle.sorte === "wifi"
                                spacing: 2
                                Layout.alignment: Qt.AlignVCenter
                                Repeater {
                                    model: 4
                                    Rectangle {
                                        required property int index
                                        width: 3
                                        height: 4 + index * 3
                                        anchors.bottom: parent.bottom
                                        radius: 1
                                        color: (ligne.modelData.force || 0) > index * 25 ? Theme.encreModule : Theme.voile(0.2)
                                    }
                                }
                            }
                            Rectangle {
                                visible: bulle.sorte === "bt"
                                width: 8; height: 8; radius: 4
                                color: ligne.modelData.connecte ? Theme.accent : Theme.voile(0.25)
                            }
                            Text {
                                Layout.fillWidth: true
                                text: ligne.modelData.nom
                                color: Theme.encreModule
                                font.family: Theme.police
                                font.pixelSize: 13
                                font.weight: ligne.modelData.connecte ? Font.DemiBold : Font.Normal
                                elide: Text.ElideRight
                            }
                            // Réseau protégé jamais utilisé : cadenas au trait (comme les autres icônes)
                            Icone {
                                visible: !ligne.occupe && !ligne.modelData.connecte && bulle.sorte === "wifi" && ligne.modelData.protege && !ligne.modelData.connu
                                trace: "M6 11h12v9H6zM8 11V8a4 4 0 0 1 8 0v3"
                                taille: 13
                                couleur: Theme.paleModule
                            }
                            Text {
                                text: ligne.occupe ? "…" : (ligne.modelData.connecte ? (bulle.sorte === "wifi" ? "✓" : Langue.t("connecté")) : "")
                                color: ligne.modelData.connecte ? Theme.accentTexte : Theme.paleModule
                                font.family: Theme.police
                                font.pixelSize: 12
                            }
                        }
                        MouseArea {
                            id: zoneLigne
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bulle.choisir(ligne.modelData)
                        }
                    }
                    // Mot de passe d'un nouveau réseau protégé, sous sa ligne
                    RowLayout {
                        visible: bulle.ouvertMdp === ligne.modelData.nom
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Layout.rightMargin: 8
                        Layout.bottomMargin: 6
                        spacing: 8
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 36
                            radius: 8
                            color: Theme.voile(0.06)
                            border.width: 1
                            border.color: mdp.activeFocus ? Theme.accent : Theme.trait
                            TextInput {
                                id: mdp
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password
                                color: Theme.encreModule
                                font.family: Theme.police
                                font.pixelSize: 13
                                clip: true
                                onVisibleChanged: if (visible) { text = ""; forceActiveFocus(); }
                                onAccepted: if (text) bulle.connecter(ligne.modelData.nom, text)
                                Keys.onEscapePressed: bulle.ouvertMdp = ""
                                Text {
                                    visible: !mdp.text
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Langue.t("Mot de passe")
                                    color: Theme.paleModule
                                    font: mdp.font
                                }
                            }
                        }
                        Bouton {
                            texte: Langue.t("Connecter")
                            plein: true
                            onClic: if (mdp.text) bulle.connecter(ligne.modelData.nom, mdp.text)
                        }
                    }
                }
            }

            Text {
                visible: bulle.erreur !== ""
                Layout.fillWidth: true
                Layout.margins: 4
                text: bulle.erreur
                color: Theme.accentTexte; font.family: Theme.police; font.pixelSize: 12
                wrapMode: Text.Wrap
            }

            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.trait; opacity: 0.6 }
            // Vers la rubrique complète
            Text {
                Layout.leftMargin: 4
                Layout.bottomMargin: 2
                text: (Theme.retro ? "▸ " : "") + Langue.t("Plus de réglages…")
                color: zonePlus.containsMouse ? Theme.accentTexte : Theme.paleModule
                font.family: Theme.police
                font.pixelSize: 12
                MouseArea {
                    id: zonePlus
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        bulle.visible = false;
                        bulle.hub.ouvrirReglages(bulle.sorte === "wifi" ? "wifi" : "bluetooth");
                    }
                }
            }
        }
    }
}
