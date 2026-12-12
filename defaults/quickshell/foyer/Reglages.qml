// Géré par Foyer. Vue Réglages du hub (maquettes P et R validées) : un accueil avec
// le compte et les rubriques ; un clic fait glisser la rubrique choisie.
// Tout ce qui touche au système passe par bin/foyer-reglages (et foyer-agenda).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "Icones.js" as Icones

Item {
    id: reglages

    property bool actif: false
    property real hauteurMax: 560
    property var pastille: null
    property var disposition: ({})         // donnée par le hub (disposition.json)
    signal fermer

    property string page: "accueil"
    property string choixImage: ""        // "photo" | "fond" quand on choisit une image
    property var etat: ({})
    property var wifi: ({ actif: false, reseaux: [] })
    property var bt: ({ actif: false, appareils: [] })
    property bool btRecherche: false
    property int lum: 100
    property bool lumDispo: false
    property var images: []
    property var agendas: []
    property var ecrans: []
    property var energieEtat: ({ capot: "veille", limiteDisponible: false, limite: null })
    property var demarrage: []
    property var instantanes: ({ disponible: false, liste: [] })
    property var stockage: null
    property var impression: null
    property string saisieWifi: ""        // réseau dont on tape le mot de passe
    property string message: ""
    property bool versLaDroite: true

    readonly property string home: Quickshell.env("HOME")
    readonly property string outil: home + "/.local/share/foyer/bin/foyer-reglages"
    readonly property string outilAgenda: home + "/.local/share/foyer/bin/foyer-agenda"
    // Liste des raccourcis et état de la session (connexion, démarrage de secours)
    property var raccourcis: []
    property var session: ({})
    FileView {
        path: reglages.home + "/.local/share/foyer/defaults/foyer/raccourcis.json"
        onLoaded: {
            try { reglages.raccourcis = JSON.parse(text()).groupes; } catch (e) { reglages.raccourcis = []; }
        }
    }
    Process { id: pSession; command: [reglages.outil, "session"]; stdout: StdioCollector { onStreamFinished: reglages.session = reglages.json(text, {}) } }
    function lireSession() { pSession.running = true; }
    // Commande longue dans un terminal qui reste ouvert à la fin (pour lire le résultat)
    function terminalGarde(titre, commande) {
        Quickshell.execDetached(["uwsm", "app", "--", "foot", "--hold", "-T", titre].concat(commande));
        fermer();
    }

    readonly property var titres: ({
        accueil: Langue.t("Réglages"), compte: Langue.t("Compte"), wifi: "Wi-Fi", bluetooth: "Bluetooth", son: Langue.t("Son"),
        ecrans: Langue.t("Écrans"), energie: Langue.t("Énergie"), entrees: Langue.t("Souris et clavier"), notifications: Langue.t("Notifications"), theme: Langue.t("Thème"),
        accessibilite: Langue.t("Accessibilité"), confidentialite: Langue.t("Confidentialité"), applications: Langue.t("Applications"),
        agendas: Langue.t("Agendas"), systeme: Langue.t("Système"), imprimantes: Langue.t("Imprimantes")
    })
    // Icônes au trait (24×24) : Icones.js
    readonly property var icones: Icones.reglages
    // Mode par défaut des bureaux (bin/foyer-bureaux, ~/.config/foyer/bureaux.json)
    property string modeBureaux: "tuiles"
    FileView {
        path: Quickshell.env("HOME") + "/.config/foyer/bureaux.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                reglages.modeBureaux = JSON.parse(text()).defaut || "tuiles";
            } catch (e) {}
        }
    }

    implicitHeight: hauteurMax
    focus: actif
    Keys.onEscapePressed: retour()

    // --- Navigation -------------------------------------------------------------
    function ouvrir(rubrique) {
        message = "";
        choixImage = "";
        saisieWifi = "";
        aller(rubrique && titres[rubrique] ? rubrique : "accueil", true);
        lireEtat();
        forceActiveFocus();
    }
    function aller(p, droite) {
        versLaDroite = droite;
        page = p;
        choixImage = "";
        message = "";
        glisse.restart();
        if (p === "wifi") lireWifi();
        if (p === "bluetooth") lireBt(false);
        if (p === "ecrans") { lireLum(); lireEcrans(); }
        if (p === "energie") lireEnergie();
        if (p === "applications") lireDemarrage();
        if (p === "systeme") { lireInstantanes(); lireStockage(); }
        if (p === "imprimantes") lireImpression();
        if (p === "agendas") lireAgendas();
    }
    // Fait défiler la rubrique jusqu'en bas (clavier : Fin).
    function versLeBas() {
        defile.contentY = Math.max(0, defile.contentHeight - defile.height);
    }
    Keys.onPressed: e => { if (e.key === Qt.Key_End) versLeBas(); else if (e.key === Qt.Key_Home) defile.contentY = 0; }
    function retour() {
        if (choixImage !== "") {
            choixImage = "";
            return;
        }
        if (page === "accueil")
            fermer();
        else
            aller("accueil", false);
    }

    // --- Lectures -------------------------------------------------------------------
    function lireEtat() { pEtat.running = false; pEtat.running = true; }
    function lireWifi() { pWifi.running = false; pWifi.running = true; }
    function lireBt(chercher) {
        btRecherche = chercher;
        pBt.running = false;
        pBt.command = [outil, "bt"].concat(chercher ? ["chercher"] : []);
        pBt.running = true;
    }
    function lireLum() { pLum.running = false; pLum.running = true; }
    function lireImages() { pImages.running = false; pImages.running = true; }
    function lireEcrans() { pEcrans.running = false; pEcrans.running = true; }
    function lireEnergie() { pEnergie.running = false; pEnergie.running = true; }
    function lireDemarrage() { pDemarrage.running = false; pDemarrage.running = true; lireWebapps(); }
    // Applis web (foyer-webapp)
    readonly property string outilWeb: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-webapp"
    property var webapps: []
    property var modelesWeb: []
    function lireWebapps() { pWeb.running = false; pWeb.running = true; if (!modelesWeb.length) { pModelesWeb.running = false; pModelesWeb.running = true; } }
    function lireInstantanes() { pInstantanes.running = false; pInstantanes.running = true; }
    function lireStockage() { pStockage.running = false; pStockage.running = true; }
    function lireImpression() { pImpression.running = false; pImpression.running = true; }
    function lireAgendas() {
        const d = new Date();
        pAgendas.running = false;
        pAgendas.command = [outilAgenda, "mois", d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0")];
        pAgendas.running = true;
    }
    property int screenpad: -1            // luminosité du ScreenPad ASUS (-1 : pas de ScreenPad)
    function json(texte, defaut) {
        try { return JSON.parse(texte); } catch (e) { return defaut; }
    }
    Process { id: pEtat; command: [reglages.outil, "etat"]; stdout: StdioCollector { onStreamFinished: reglages.etat = reglages.json(text, reglages.etat) } }
    Process { id: pWifi; command: [reglages.outil, "wifi"]; stdout: StdioCollector { onStreamFinished: reglages.wifi = reglages.json(text, reglages.wifi) } }
    Process { id: pBt; stdout: StdioCollector { onStreamFinished: { reglages.bt = reglages.json(text, reglages.bt); reglages.btRecherche = false; } } }
    Process {
        id: pLum
        command: [reglages.outil, "luminosite"]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = reglages.json(text, null);
                if (d) { reglages.lum = d.valeur; reglages.lumDispo = d.disponible; reglages.screenpad = d.screenpad === undefined ? -1 : d.screenpad; }
            }
        }
    }
    Process { id: pWeb; command: [reglages.outilWeb, "liste"]; stdout: StdioCollector { onStreamFinished: reglages.webapps = reglages.json(text, []) } }
    Process { id: pModelesWeb; command: [reglages.outilWeb, "modeles"]; stdout: StdioCollector { onStreamFinished: reglages.modelesWeb = reglages.json(text, []) } }
    Process { id: pImages; command: [reglages.outil, "images"]; stdout: StdioCollector { onStreamFinished: reglages.images = reglages.json(text, []) } }
    Process { id: pEcrans; command: [reglages.outil, "ecrans"]; stdout: StdioCollector { onStreamFinished: reglages.ecrans = reglages.json(text, []) } }
    Process { id: pEnergie; command: [reglages.outil, "energie-etat"]; stdout: StdioCollector { onStreamFinished: reglages.energieEtat = reglages.json(text, reglages.energieEtat) } }
    Process { id: pDemarrage; command: [reglages.outil, "demarrage"]; stdout: StdioCollector { onStreamFinished: reglages.demarrage = reglages.json(text, []) } }
    Process { id: pInstantanes; command: [reglages.outil, "instantanes"]; stdout: StdioCollector { onStreamFinished: reglages.instantanes = reglages.json(text, reglages.instantanes) } }
    Process { id: pImpression; command: [reglages.outil, "imprimantes"]; stdout: StdioCollector { onStreamFinished: reglages.impression = reglages.json(text, reglages.impression) } }
    Process { id: pStockage; command: [reglages.outil, "stockage"]; stdout: StdioCollector { onStreamFinished: reglages.stockage = reglages.json(text, reglages.stockage) } }
    Process { id: pAgendas; stdout: StdioCollector { onStreamFinished: reglages.agendas = (reglages.json(text, {}).agendas || []) } }
    Timer {
        interval: 10000
        repeat: true
        running: reglages.actif && reglages.page === "wifi" && reglages.saisieWifi === ""
        onTriggered: reglages.lireWifi()
    }

    // --- Actions : une file, exécutées l'une après l'autre ------------------------
    property var file: []
    property var courante: null
    function agir(args, apres, erreur, entree) {
        file = file.concat([{ cmd: [outil].concat(args), apres: apres, erreur: erreur, entree: entree }]);
        suivante();
    }
    function agirCmd(cmd, apres) {
        file = file.concat([{ cmd: cmd, apres: apres }]);
        suivante();
    }
    function suivante() {
        if (courante || file.length === 0)
            return;
        courante = file[0];
        file = file.slice(1);
        pAction.command = courante.cmd;
        pAction.running = true;
    }
    Process {
        id: pAction
        stdinEnabled: true
        onStarted: {
            if (reglages.courante && reglages.courante.entree !== undefined)
                write(reglages.courante.entree + "\n");
        }
        onExited: code => {
            const t = reglages.courante;
            reglages.courante = null;
            if (t) {
                if (code !== 0 && t.erreur) reglages.message = t.erreur;
                if (t.apres) t.apres(code);
            }
            reglages.suivante();
        }
    }
    function terminal(titre, commande) {
        Quickshell.execDetached(["uwsm", "app", "--", "foot", "-T", titre].concat(commande));
        fermer();
    }

    // --- Raccourcis vers les valeurs ----------------------------------------------
    function r(chemin, defaut) {
        let o = etat.reglages || {};
        for (const k of chemin.split(".")) {
            if (o && typeof o === "object" && k in o) o = o[k];
            else return defaut;
        }
        return o;
    }
    function octets(n) {
        if (!n) return "—";
        const u = [Langue.fr ? "o" : "B", Langue.t("Ko"), Langue.t("Mo"), Langue.t("Go"), Langue.t("To")];
        let i = 0;
        while (n >= 1024 && i < 4) { n /= 1024; i++; }
        return (n >= 100 ? Math.round(n) : n.toFixed(1)).toString().replace(".", ",") + " " + u[i];
    }
    function nomAppli(id) {
        if (!id) return "—";
        const e = DesktopEntries.byId(id.replace(/\.desktop$/, ""));
        return e ? e.name : id.replace(/\.desktop$/, "");
    }
    readonly property var batterie: UPower.displayDevice
    function etatRubrique(cle) {
        switch (cle) {
        case "wifi": {
            if (r("avion", false)) return Langue.t("Mode avion");
            const c = (wifi.reseaux || []).find(w => w.connecte);
            return wifi.actif ? (c ? c.nom : Langue.t("Non connecté")) : Langue.t("Désactivé");
        }
        case "bluetooth": {
            const c = (bt.appareils || []).filter(a => a.connecte);
            return bt.actif ? (c.length ? c[0].nom + Langue.t(" connecté") : Langue.t("Activé")) : Langue.t("Désactivé");
        }
        case "son": {
            const s = Pipewire.defaultAudioSink;
            return s ? Math.round((s.audio ? s.audio.volume : 0) * 100) + " %" + (s.audio && s.audio.muted ? Langue.t(" · muet") : "") : "—";
        }
        case "ecrans": return r("nuit.mode", "non") !== "non" ? Langue.t("Éclairage nocturne") : (ecrans.length > 1 ? ecrans.length + Langue.t(" écrans") : Langue.t("Luminosité, taille"));
        case "energie": return batterie && batterie.isLaptopBattery ? Langue.t("Batterie ") + Math.round(batterie.percentage * 100) + " %" : Langue.t("Veille, capot");
        case "entrees": return Langue.t("Pavé tactile, clavier");
        case "notifications": return pastille && pastille.nePasDeranger ? Langue.t("Ne pas déranger") : Langue.t("Activées");
        case "theme": return (etat.theme ? etat.theme.base : "braise").replace(/^./, c => c.toUpperCase());
        case "accessibilite": return Theme.animations ? Langue.t("Texte, animations") : Langue.t("Animations réduites");
        case "confidentialite": return Langue.t("Fichiers récents, corbeille");
        case "applications": return Langue.t("Par défaut, démarrage, applis web");
        case "agendas": return Langue.t("Agendas branchés");
        case "systeme": return Langue.t("Mises à jour, instantanés");
        case "imprimantes": return Langue.t("Imprimantes, scanners");
        }
        return "";
    }

    // Premier coup d'œil : état Wi-Fi et Bluetooth pour les tuiles
    onActifChanged: if (actif) { lireWifi(); lireBt(false); lireEcrans(); }

    // --- Mise en page -----------------------------------------------------------------
    PwObjectTracker {
        objects: Pipewire.nodes.values.filter(n => n.audio)
    }

    Item {
        id: contenu
        width: parent.width
        height: parent.height
        NumberAnimation {
            id: glisse
            target: contenu
            property: "x"
            from: reglages.versLaDroite ? 36 : -36
            to: 0
            duration: Theme.duree
            easing.type: Easing.OutCubic
        }
        opacity: glisse.running ? 0.35 + 0.65 * (1 - Math.abs(contenu.x) / 36) : 1

        // En-tête
        RowLayout {
            id: entete
            width: parent.width
            spacing: 12
            Bouton {
                visible: reglages.page !== "accueil"
                glyphe: "‹"
                rond: true
                onClic: reglages.retour()
            }
            Text {
                visible: reglages.page !== "accueil"
                text: Langue.t("Réglages ›")
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 13
            }
            Text {
                text: reglages.titres[reglages.page] || ""
                color: Theme.texte
                font.family: Theme.police
                font.pixelSize: reglages.page === "accueil" ? 26 : 22
                font.weight: reglages.page === "accueil" ? Font.Bold : Font.DemiBold
            }
            Item { Layout.fillWidth: true }
            Text {
                visible: reglages.page === "accueil"
                text: Langue.t("Tape aussi « wifi », « son »… dans la recherche")
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 12
            }
            Interrupteur {
                visible: reglages.page === "wifi" || reglages.page === "bluetooth"
                actif: reglages.page === "wifi" ? reglages.wifi.actif : reglages.bt.actif
                onBascule: v => {
                    if (reglages.page === "wifi") {
                        reglages.wifi = Object.assign({}, reglages.wifi, { actif: v, reseaux: v ? reglages.wifi.reseaux : [] });
                        reglages.agir(["wifi", v ? "on" : "off"], () => reglages.lireWifi());
                    } else {
                        reglages.bt = Object.assign({}, reglages.bt, { actif: v });
                        reglages.agir(["bt", v ? "on" : "off"], () => reglages.lireBt(false));
                    }
                }
            }
        }

        Text {
            id: bandeau
            visible: reglages.message !== ""
            anchors.top: entete.bottom
            anchors.topMargin: 8
            width: parent.width
            text: reglages.message
            color: Theme.danger
            font.family: Theme.police
            font.pixelSize: 13
            wrapMode: Text.Wrap
        }

        Flickable {
            id: defile
            anchors.top: bandeau.visible ? bandeau.bottom : entete.bottom
            anchors.topMargin: 16
            anchors.bottom: parent.bottom
            width: parent.width
            clip: true
            contentHeight: chargeur.item ? chargeur.item.implicitHeight + 8 : 0
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: defile.contentHeight > defile.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
            Loader {
                id: chargeur
                width: defile.width
                sourceComponent: reglages.choixImage !== "" ? vueImages : ({
                    accueil: vueAccueil, compte: vueCompte, wifi: vueWifi, bluetooth: vueBt, son: vueSon, ecrans: vueEcrans,
                    energie: vueEnergie, entrees: vueEntrees, notifications: vueNotifications, theme: vueTheme, accessibilite: vueAccessibilite,
                    confidentialite: vueConfidentialite, applications: vueDefauts, agendas: vueAgendas, systeme: vueSysteme, imprimantes: vueImprimantes
                })[reglages.page] || vueAccueil
                onLoaded: defile.contentY = 0
            }
        }
    }

    // ===================== Accueil =====================
    Component {
        id: vueAccueil
        ColumnLayout {
            spacing: 12
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 82
                radius: Theme.arrondiCarte
                color: zoneCompte.containsMouse ? Theme.carteChoisie : Theme.carte
                border.width: 1
                border.color: Theme.trait
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 16
                    Avatar { taille: 54; nom: reglages.etat.compte ? reglages.etat.compte.nom : ""; photo: reglages.etat.compte && reglages.etat.compte.photo ? reglages.etat.compte.photoChemin : "" }
                    ColumnLayout {
                        spacing: 3
                        Layout.fillWidth: true
                        Text {
                            text: reglages.etat.compte ? reglages.etat.compte.nom : ""
                            color: Theme.texte
                            font.family: Theme.police
                            font.pixelSize: 18
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: (reglages.etat.compte ? reglages.etat.compte.utilisateur : "") + Langue.t(" · photo, nom, mot de passe, fond d'écran")
                            color: Theme.discret
                            font.family: Theme.police
                            font.pixelSize: 13
                        }
                    }
                    Text { text: "›"; color: Theme.discret; font.pixelSize: 22 }
                }
                MouseArea {
                    id: zoneCompte
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: reglages.aller("compte", true)
                }
            }
            GridLayout {
                Layout.fillWidth: true
                columns: 5
                rowSpacing: 10
                columnSpacing: 10
                Repeater {
                    model: ["wifi", "bluetooth", "son", "ecrans", "energie", "entrees", "notifications", "theme", "accessibilite", "confidentialite", "applications", "agendas", "imprimantes", "systeme"]
                    delegate: Rectangle {
                        id: tuile
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: 112
                        radius: Theme.arrondiCarte
                        color: zoneTuile.containsMouse ? Theme.carteChoisie : Theme.carte
                        border.width: 1
                        border.color: Theme.trait
                        // Pas de « y » ici : la grille place les tuiles, on décale seulement le dessin.
                        transform: Translate { y: zoneTuile.containsMouse ? -2 : 0 }
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 6
                            Rectangle {
                                implicitWidth: 34
                                implicitHeight: 34
                                radius: 11
                                color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                                Icone { anchors.centerIn: parent; trace: reglages.icones[tuile.modelData]; taille: 20; couleur: Theme.accentClair }
                            }
                            Item { Layout.fillHeight: true }
                            Text {
                                Layout.fillWidth: true
                                text: reglages.titres[tuile.modelData]
                                color: Theme.texte
                                font.family: Theme.police
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                lineHeight: 0.95
                            }
                            Text {
                                Layout.fillWidth: true
                                text: reglages.etatRubrique(tuile.modelData)
                                color: Theme.discret
                                font.family: Theme.police
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                        MouseArea {
                            id: zoneTuile
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: reglages.aller(tuile.modelData, true)
                        }
                    }
                }
            }
        }
    }

    // ===================== Compte =====================
    Component {
        id: vueCompte
        RowLayout {
            spacing: 22
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 160
                spacing: 10
                Avatar { taille: 112; Layout.alignment: Qt.AlignHCenter; nom: reglages.etat.compte ? reglages.etat.compte.nom : ""; photo: reglages.etat.compte && reglages.etat.compte.photo ? reglages.etat.compte.photoChemin : "" }
                Bouton {
                    Layout.alignment: Qt.AlignHCenter
                    texte: Langue.t("Changer la photo")
                    onClic: { reglages.choixImage = "photo"; reglages.lireImages(); }
                }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Langue.t("Aussi sur l'écran de verrouillage")
                    color: Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 10
                Etiquette { texte: Langue.t("Nom affiché") }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 42
                    radius: 12
                    color: Qt.rgba(0, 0, 0, 0.2)
                    border.width: 1
                    border.color: champNom.activeFocus ? Theme.accent : Theme.trait
                    TextField {
                        id: champNom
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        background: null
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 15
                        text: reglages.etat.compte ? reglages.etat.compte.nom : ""
                        onEditingFinished: {
                            if (reglages.etat.compte && text.trim() && text.trim() !== reglages.etat.compte.nom)
                                reglages.agir(["nom", text.trim()], () => reglages.lireEtat());
                        }
                        Keys.onEscapePressed: reglages.retour()
                    }
                }
                Ligne { titre: Langue.t("Nom d'utilisateur"); valeur: reglages.etat.compte ? reglages.etat.compte.utilisateur : "" }
                Ligne {
                    titre: Langue.t("Mot de passe")
                    bouton: Langue.t("Changer…")
                    onAction: reglages.terminal(Langue.t("Mot de passe"), ["passwd"])
                }
                LigneSegments {
                    titre: Langue.t("Langue de l'interface")
                    choix: [{ nom: "Français", valeur: "fr" }, { nom: "English", valeur: "en" }]
                    valeur: Langue.code
                    onChoisi: v => reglages.agir(["langue", v], () => {}, Langue.t("Changement refusé."))
                }
                Ligne {
                    titre: Langue.t("Fond d'écran")
                    bouton: Langue.t("Changer")
                    onAction: { reglages.choixImage = "fond"; reglages.lireImages(); }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    Bouton { texte: Langue.t("Fond aux couleurs du thème"); onClic: reglages.agir(["fond", "theme"]) }
                }
            }
        }
    }

    // Choix d'une image (photo du compte ou fond d'écran)
    Component {
        id: vueImages
        ColumnLayout {
            spacing: 12
            Text {
                text: reglages.choixImage === "photo" ? Langue.t("Choisis une photo (elle sera recadrée en carré)") : Langue.t("Choisis un fond d'écran")
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 13
            }
            Text {
                visible: reglages.images.length === 0
                text: Langue.t("Aucune image trouvée dans Images, Bureau ou Téléchargements.")
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 14
            }
            GridLayout {
                Layout.fillWidth: true
                columns: 4
                rowSpacing: 10
                columnSpacing: 10
                Repeater {
                    model: reglages.images
                    delegate: Rectangle {
                        id: vignette
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: reglages.choixImage === "photo" ? 130 : 92
                        radius: 14
                        color: Theme.carte
                        clip: true
                        border.width: zoneImg.containsMouse ? 2 : 1
                        border.color: zoneImg.containsMouse ? Theme.accent : Theme.trait
                        Image {
                            anchors.fill: parent
                            anchors.margins: 2
                            source: "file://" + vignette.modelData
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 320
                            asynchronous: true
                        }
                        MouseArea {
                            id: zoneImg
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const genre = reglages.choixImage;
                                reglages.choixImage = "";
                                reglages.agir([genre, vignette.modelData], () => reglages.lireEtat(), genre === "photo" ? Langue.t("La photo n'a pas pu être changée.") : Langue.t("Le fond n'a pas pu être changé."));
                            }
                        }
                    }
                }
            }
        }
    }

    // ===================== Wi-Fi =====================
    Component {
        id: vueWifi
        ColumnLayout {
            spacing: 8
            Carte {
                Layout.fillWidth: true
                LigneInter {
                    titre: Langue.t("Mode avion")
                    aide: Langue.t("Coupe le Wi-Fi et le Bluetooth d'un coup")
                    actif: reglages.r("avion", false)
                    onBascule: v => reglages.basculerAvion(v)
                }
            }
            Etiquette { texte: reglages.wifi.actif ? Langue.t("Réseaux disponibles") : Langue.t("Wi-Fi désactivé"); Layout.topMargin: 4 }
            Text {
                visible: reglages.wifi.actif && (reglages.wifi.reseaux || []).length === 0
                text: Langue.t("Recherche des réseaux…")
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 14
            }
            Repeater {
                model: reglages.wifi.actif ? reglages.wifi.reseaux : []
                delegate: Rectangle {
                    id: reseau
                    required property var modelData
                    readonly property bool deplie: reglages.saisieWifi === modelData.nom
                    Layout.fillWidth: true
                    implicitHeight: 48 + (deplie ? 46 : 0)
                    radius: 16
                    color: modelData.connecte || deplie ? Theme.voile(0.07) : Theme.voile(0.035)
                    border.width: 1
                    border.color: modelData.connecte ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45) : Theme.voile(0.06)
                    RowLayout {
                        x: 14
                        width: parent.width - 28
                        height: 48
                        spacing: 12
                        Row {
                            spacing: 2
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredHeight: 13
                            Repeater {
                                model: 4
                                delegate: Rectangle {
                                    required property int index
                                    y: 13 - height
                                    width: 3
                                    height: 4 + index * 3
                                    radius: 1
                                    color: reseau.modelData.force >= (index + 1) * 22 ? Theme.texte : Qt.rgba(Theme.texte.r, Theme.texte.g, Theme.texte.b, 0.2)
                                }
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: reseau.modelData.nom
                            color: Theme.texte
                            font.family: Theme.police
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }
                        Text {
                            text: reseau.modelData.connecte ? Langue.t("Connecté") : (reseau.modelData.connu ? Langue.t("Enregistré") : "")
                            color: reseau.modelData.connecte ? Theme.accentClair : Theme.discret
                            font.family: Theme.police
                            font.pixelSize: 12
                        }
                        Icone {
                            visible: reseau.modelData.protege
                            nom: "cadenas"
                            taille: 14
                            couleur: Theme.discret
                        }
                        Bouton {
                            visible: reseau.modelData.connu
                            texte: Langue.t("Oublier")
                            onClic: reglages.agir(["wifi-oublier", reseau.modelData.nom], () => reglages.lireWifi())
                        }
                    }
                    MouseArea {
                        width: parent.width - 100
                        height: 48
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const w = reseau.modelData;
                            if (w.connecte) return;
                            if (w.protege && !w.connu) {
                                reglages.saisieWifi = reseau.deplie ? "" : w.nom;
                                return;
                            }
                            reglages.message = "";
                            reglages.agir(["wifi-connecter", w.nom], () => reglages.lireWifi(), Langue.t("Connexion à « ") + w.nom + Langue.t(" » impossible."), "");
                        }
                    }
                    RowLayout {
                        visible: reseau.deplie
                        x: 33
                        y: 48
                        width: parent.width - 47
                        spacing: 8
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 34
                            radius: 10
                            color: Qt.rgba(0, 0, 0, 0.2)
                            border.width: 1
                            border.color: Theme.trait
                            TextField {
                                id: mdp
                                anchors.fill: parent
                                background: null
                                echoMode: TextInput.Password
                                placeholderText: Langue.t("Mot de passe")
                                placeholderTextColor: Theme.discret
                                color: Theme.texte
                                font.family: Theme.police
                                font.pixelSize: 13
                                onVisibleChanged: if (visible) forceActiveFocus()
                                Keys.onReturnPressed: connecter.clic()
                                Keys.onEscapePressed: reglages.saisieWifi = ""
                            }
                        }
                        Bouton {
                            id: connecter
                            texte: Langue.t("Se connecter")
                            plein: true
                            onClic: {
                                const nom = reseau.modelData.nom;
                                reglages.saisieWifi = "";
                                reglages.message = "";
                                reglages.agir(["wifi-connecter", nom], () => reglages.lireWifi(), Langue.t("Connexion à « ") + nom + Langue.t(" » impossible : mot de passe ?"), mdp.text);
                            }
                        }
                    }
                }
            }
            Lien {
                texte: Langue.t("Réglages avancés… (réseau caché, Wi-Fi d'entreprise, IP fixe)")
                onClic: reglages.terminal(Langue.t("Réseau"), ["nmtui"])
            }
        }
    }

    // ===================== Bluetooth =====================
    Component {
        id: vueBt
        ColumnLayout {
            spacing: 8
            Carte {
                Layout.fillWidth: true
                LigneInter {
                    titre: Langue.t("Mode avion")
                    aide: Langue.t("Coupe le Wi-Fi et le Bluetooth d'un coup")
                    actif: reglages.r("avion", false)
                    onBascule: v => reglages.basculerAvion(v)
                }
            }
            Etiquette { texte: Langue.t("Mes appareils"); Layout.topMargin: 4 }
            Text {
                visible: reglages.bt.actif && (reglages.bt.appareils || []).filter(a => a.appaire).length === 0
                text: Langue.t("Aucun appareil appairé.")
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 14
            }
            Repeater {
                model: reglages.bt.actif ? (reglages.bt.appareils || []).filter(a => a.appaire) : []
                delegate: Appareil {
                    modele: modelData
                    onAction: act => reglages.actionBt(act, modelData)
                }
            }
            RowLayout {
                visible: reglages.bt.actif
                Layout.topMargin: 8
                Etiquette { texte: Langue.t("À proximité") }
                Item { Layout.fillWidth: true }
                Bouton {
                    texte: reglages.btRecherche ? Langue.t("Recherche…") : Langue.t("Rechercher")
                    actif: !reglages.btRecherche
                    onClic: reglages.lireBt(true)
                }
            }
            Text {
                visible: reglages.bt.actif
                text: reglages.btRecherche ? Langue.t("Mets ton appareil en mode appairage…") : Langue.t("Clique sur Rechercher, puis choisis l'appareil.")
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 13
            }
            Repeater {
                model: reglages.bt.actif ? (reglages.bt.appareils || []).filter(a => !a.appaire) : []
                delegate: Appareil {
                    modele: modelData
                    onAction: act => reglages.actionBt(act, modelData)
                }
            }
        }
    }
    function basculerAvion(v) {
        const e = Object.assign({}, etat);
        e.reglages = Object.assign({}, e.reglages || {}, { avion: v });
        etat = e;
        agir(["avion", v ? 1 : 0], () => { reglages.lireWifi(); reglages.lireBt(false); });
    }
    function actionBt(act, m) {
        message = "";
        agir(["bt-action", act, m.mac], () => reglages.lireBt(false), act === "appairer" ? Langue.t("Appairage avec « ") + m.nom + Langue.t(" » impossible.") : "« " + m.nom + Langue.t(" » ne répond pas."));
    }
    // ===================== Son =====================
    Component {
        id: vueSon
        GridLayout {
            id: grilleSon
            columns: 2
            columnSpacing: 14
            rowSpacing: 14
            readonly property var sorties: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && (n.properties || {})["media.class"] === "Audio/Sink")
            readonly property var entrees: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && (n.properties || {})["media.class"] === "Audio/Source")
            readonly property var applis: Pipewire.nodes.values.filter(n => n.audio && n.isStream && (n.properties || {})["media.class"] === "Stream/Output/Audio" && !String((n.properties || {})["application.name"] || "").toLowerCase().includes("cava"))
            Carte {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.alignment: Qt.AlignTop
                Etiquette { texte: Langue.t("Sortie") }
                Repeater {
                    model: grilleSon.sorties
                    delegate: ChoixRadio {
                        required property var modelData
                        texte: modelData.description || modelData.nickname || modelData.name
                        pris: Pipewire.defaultAudioSink === modelData
                        onClic: Pipewire.preferredDefaultAudioSink = modelData
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    Text { text: Langue.t("Volume"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 13; Layout.fillWidth: true }
                    Text {
                        text: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio ? Math.round(Pipewire.defaultAudioSink.audio.volume * 100) + " %" : "—"
                        color: Theme.discret; font.family: Theme.police; font.pixelSize: 13
                    }
                }
                Curseur {
                    Layout.fillWidth: true
                    de: 0; a: 100
                    valeur: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio ? Pipewire.defaultAudioSink.audio.volume * 100 : 0
                    onDeplace: v => { if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio) Pipewire.defaultAudioSink.audio.volume = v / 100; }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: Langue.t("Couper le son"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 13; Layout.fillWidth: true }
                    Interrupteur {
                        actif: !!(Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio && Pipewire.defaultAudioSink.audio.muted)
                        onBascule: v => { if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio) Pipewire.defaultAudioSink.audio.muted = v; }
                    }
                }
            }
            Carte {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.alignment: Qt.AlignTop
                Etiquette { texte: Langue.t("Entrée") }
                Repeater {
                    model: grilleSon.entrees
                    delegate: ChoixRadio {
                        required property var modelData
                        texte: modelData.description || modelData.nickname || modelData.name
                        pris: Pipewire.defaultAudioSource === modelData
                        onClic: Pipewire.preferredDefaultAudioSource = modelData
                    }
                }
                Etiquette { texte: Langue.t("Par application"); Layout.topMargin: 8 }
                Text {
                    visible: grilleSon.applis.length === 0
                    text: Langue.t("Aucune application ne joue de son.")
                    color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                }
                Repeater {
                    model: grilleSon.applis
                    delegate: ColumnLayout {
                        id: fluxAppli
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: (modelData.properties || {})["application.name"] || modelData.description || modelData.name
                            color: Theme.texte; font.family: Theme.police; font.pixelSize: 13
                        }
                        Curseur {
                            Layout.fillWidth: true
                            valeur: fluxAppli.modelData.audio ? fluxAppli.modelData.audio.volume * 100 : 0
                            onDeplace: v => { if (fluxAppli.modelData.audio) fluxAppli.modelData.audio.volume = v / 100; }
                        }
                    }
                }
            }
            // Petits sons d'interface (touches, ouverture du hub, notifications)
            Carte {
                Layout.fillWidth: true
                Layout.columnSpan: 2
                LigneInter {
                    titre: Langue.t("Sons du système")
                    aide: Langue.t("Petit clic des touches, ouverture du hub, notifications, capture d'écran")
                    actif: Sons.actifs
                    onBascule: v => reglages.agir(["sons", v ? "oui" : "non"], () => { if (v) Sons.essayer("notification"); })
                }
                RowLayout {
                    visible: Sons.actifs
                    Layout.fillWidth: true
                    spacing: 12
                    Text { text: Langue.t("Volume des sons"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 13 }
                    Curseur {
                        Layout.fillWidth: true
                        de: 0; a: 100
                        valeur: Sons.volume * 100
                        onLache: v => reglages.agir(["sons", "oui", (v / 100).toFixed(2)], () => Sons.essayer("touche"))
                    }
                }
            }
        }
    }

    // ===================== Imprimantes et scanners =====================
    Component {
        id: vueImprimantes
        ColumnLayout {
            id: colImp
            spacing: 12
            readonly property var d: reglages.impression || { imprimantes: [], defaut: "", travaux: [], scanners: [], service: true }
            Carte {
                Layout.fillWidth: true
                RowLayout {
                    Layout.fillWidth: true
                    Etiquette { texte: Langue.t("Imprimantes"); Layout.fillWidth: true }
                    Bouton { texte: Langue.t("Actualiser"); onClic: reglages.lireImpression() }
                    Bouton { texte: Langue.t("+ Ajouter une imprimante"); plein: true; onClic: { Quickshell.execDetached(["uwsm", "app", "--", "system-config-printer"]); reglages.fermer(); } }
                }
                Text {
                    visible: !reglages.impression
                    text: Langue.t("Recherche des imprimantes…")
                    color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                }
                Text {
                    visible: !!reglages.impression && !colImp.d.service
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: Langue.t("Le service d'impression (CUPS) n'est pas démarré. « foyer update » l'installe et le lance.")
                    color: Theme.accentTexte; font.family: Theme.police; font.pixelSize: 12
                }
                Text {
                    visible: !!reglages.impression && colImp.d.service && colImp.d.imprimantes.length === 0
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: Langue.t("Aucune imprimante. Les imprimantes réseau récentes (Wi-Fi, « AirPrint ») apparaissent seules ; sinon, « Ajouter une imprimante ».")
                    color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                }
                Repeater {
                    model: colImp.d.imprimantes
                    delegate: RowLayout {
                        id: imp
                        required property var modelData
                        readonly property bool parDefaut: modelData.nom === reglages.impression.defaut
                        Layout.fillWidth: true
                        spacing: 10
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text { text: imp.modelData.nom.replace(/_/g, " "); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
                            Text { text: (imp.parDefaut ? Langue.t("Par défaut · ") : "") + (imp.modelData.etat || "—"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12 }
                        }
                        Bouton { visible: !imp.parDefaut; texte: Langue.t("Par défaut"); onClic: reglages.agir(["imprimante", "defaut", imp.modelData.nom], () => reglages.lireImpression()) }
                        Bouton { texte: Langue.t("Page de test"); onClic: reglages.agir(["imprimante", "test", imp.modelData.nom], () => reglages.message = Langue.t("Page de test envoyée."), Langue.t("Page de test impossible.")) }
                    }
                }
            }
            Carte {
                Layout.fillWidth: true
                visible: !!reglages.impression && reglages.impression.travaux.length > 0
                Etiquette { texte: Langue.t("En cours d'impression") }
                Repeater {
                    model: reglages.impression ? reglages.impression.travaux : []
                    delegate: Ligne {
                        required property var modelData
                        titre: modelData.id
                        valeur: modelData.proprietaire
                        bouton: Langue.t("Annuler")
                        onAction: reglages.agir(["imprimante", "annuler", modelData.id], () => reglages.lireImpression())
                    }
                }
            }
            Carte {
                Layout.fillWidth: true
                RowLayout {
                    Layout.fillWidth: true
                    Etiquette { texte: Langue.t("Scanners"); Layout.fillWidth: true }
                    Bouton { texte: Langue.t("Numériser"); plein: true; onClic: { Quickshell.execDetached(["uwsm", "app", "--", "simple-scan"]); reglages.fermer(); } }
                }
                Text {
                    visible: !!reglages.impression && reglages.impression.scanners.length === 0
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: Langue.t("Aucun scanner détecté. Branche-le en USB ou allume-le sur le même réseau, puis « Actualiser ».")
                    color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                }
                Repeater {
                    model: reglages.impression ? reglages.impression.scanners : []
                    delegate: Ligne {
                        required property var modelData
                        titre: modelData.nom
                        valeur: modelData.id.split(":")[0]
                    }
                }
            }
        }
    }

    // ===================== Écrans =====================
    Component {
        id: vueEcrans
        ColumnLayout {
            spacing: 12
            Carte {
                Layout.fillWidth: true
                visible: reglages.lumDispo
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: Langue.t("Luminosité"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
                    Text { text: reglages.lum + " %"; color: Theme.discret; font.family: Theme.police; font.pixelSize: 13 }
                }
                Curseur {
                    Layout.fillWidth: true
                    de: 5; a: 100
                    valeur: reglages.lum
                    onDeplace: v => { reglages.lum = v; lumDelai.restart(); }
                    onLache: v => { reglages.lum = v; lumDelai.restart(); }
                    Timer {
                        id: lumDelai
                        interval: 120
                        onTriggered: reglages.agir(["luminosite", reglages.lum])
                    }
                }
            }
            // ScreenPad (écran du pavé tactile des Zenbook) : luminosité, 0 % = éteint
            Carte {
                Layout.fillWidth: true
                visible: reglages.screenpad >= 0
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: Langue.t("ScreenPad (écran du pavé tactile)"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
                    Text { text: reglages.screenpad > 0 ? reglages.screenpad + " %" : Langue.t("éteint"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 13 }
                }
                Curseur {
                    Layout.fillWidth: true
                    de: 0; a: 100
                    valeur: Math.max(0, reglages.screenpad)
                    onDeplace: v => { reglages.screenpad = v; spDelai.restart(); }
                    onLache: v => { reglages.screenpad = v; spDelai.restart(); }
                    Timer {
                        id: spDelai
                        interval: 150
                        onTriggered: reglages.agir(["luminosite", "screenpad", reglages.screenpad])
                    }
                }
            }
            Carte {
                Layout.fillWidth: true
                LigneSegments {
                    titre: Langue.t("Éclairage nocturne")
                    choix: [{ nom: Langue.t("Non"), valeur: "non" }, { nom: Langue.t("Le soir"), valeur: "soir" }, { nom: Langue.t("Toujours"), valeur: "toujours" }]
                    valeur: reglages.r("nuit.mode", "non")
                    onChoisi: v => reglages.changerNuit("mode", v)
                }
                Text {
                    visible: reglages.r("nuit.mode", "non") === "soir"
                    text: Langue.t("De ") + reglages.r("nuit.debut", "21:00") + Langue.t(" à ") + reglages.r("nuit.fin", "07:00")
                    color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                }
                ColumnLayout {
                    visible: reglages.r("nuit.mode", "non") !== "non"
                    Layout.fillWidth: true
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: Langue.t("Intensité"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 13; Layout.fillWidth: true }
                        Text { text: reglages.r("nuit.temperature", 4500) + Langue.t(" K"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12 }
                    }
                    // Curseur inversé : à droite = plus chaud (température plus basse)
                    Curseur {
                        Layout.fillWidth: true
                        de: 0; a: 3500; pas: 100
                        valeur: 6000 - reglages.r("nuit.temperature", 4500)
                        onLache: v => reglages.changerNuit("temperature", 6000 - v)
                    }
                }
            }
            Carte {
                Layout.fillWidth: true
                LigneSegments {
                    titre: Langue.t("Taille de l'affichage")
                    choix: [{ nom: Langue.t("Auto"), valeur: "auto" }, { nom: "100 %", valeur: 1 }, { nom: "125 %", valeur: 1.25 }, { nom: "150 %", valeur: 1.5 }, { nom: "200 %", valeur: 2 }]
                    valeur: reglages.r("ecran.echelle", "auto")
                    onChoisi: v => reglages.agir(["entrees", "echelle=" + v], () => reglages.lireEtat())
                }
            }
            Etiquette { texte: reglages.ecrans.length > 1 ? reglages.ecrans.length + Langue.t(" écrans branchés") : Langue.t("Écran"); Layout.topMargin: 4 }
            Repeater {
                model: reglages.ecrans
                delegate: Carte {
                    id: carteEcran
                    required property var modelData
                    readonly property var reg: modelData.reglage || {}
                    readonly property string principal: (reglages.ecrans.find(e => e.interne) || reglages.ecrans[0] || {}).nom || ""
                    Layout.fillWidth: true
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: (carteEcran.modelData.interne ? Langue.t("Écran du portable") : (carteEcran.modelData.description || carteEcran.modelData.nom))
                                color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; font.weight: Font.Medium
                            }
                            Text {
                                text: carteEcran.modelData.nom + " · " + carteEcran.modelData.largeur + "×" + carteEcran.modelData.hauteur + " · " + carteEcran.modelData.frequence + " Hz"
                                color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                            }
                        }
                        Interrupteur {
                            visible: reglages.ecrans.length > 1
                            actif: carteEcran.modelData.actif
                            onBascule: v => reglages.changerEcran(carteEcran.modelData.nom, ["actif=" + (v ? 1 : 0)])
                        }
                    }
                    LigneSegments {
                        visible: !carteEcran.modelData.interne && reglages.ecrans.length > 1
                        titre: Langue.t("Place")
                        choix: [{ nom: Langue.t("À gauche"), valeur: "auto-left" }, { nom: Langue.t("À droite"), valeur: "auto-right" }, { nom: Langue.t("Au-dessus"), valeur: "auto-up" }, { nom: Langue.t("Recopie"), valeur: "recopie" }]
                        valeur: carteEcran.reg.recopie ? "recopie" : (carteEcran.reg.position || "auto-right")
                        onChoisi: v => reglages.changerEcran(carteEcran.modelData.nom, v === "recopie" ? ["recopie=" + carteEcran.principal] : ["recopie=", "position=" + v])
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: carteEcran.modelData.modes.length > 1
                        spacing: 6
                        Text { text: Langue.t("Résolution"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: carteEcran.modelData.modes
                                delegate: Bouton {
                                    required property var modelData
                                    readonly property string actuel: carteEcran.reg.mode || (carteEcran.modelData.largeur + "x" + carteEcran.modelData.hauteur + "@" + carteEcran.modelData.frequence)
                                    texte: modelData.replace("x", "×").replace("@", " · ") + " Hz"
                                    plein: modelData === actuel
                                    onClic: reglages.changerEcran(carteEcran.modelData.nom, ["mode=" + modelData])
                                }
                            }
                        }
                    }
                    LigneSegments {
                        titre: Langue.t("Orientation")
                        choix: [{ nom: Langue.t("Normale"), valeur: 0 }, { nom: "90°", valeur: 1 }, { nom: "180°", valeur: 2 }, { nom: "270°", valeur: 3 }]
                        valeur: carteEcran.reg.rotation !== undefined ? carteEcran.reg.rotation : carteEcran.modelData.rotation
                        onChoisi: v => reglages.changerEcran(carteEcran.modelData.nom, ["rotation=" + v])
                    }
                }
            }
            Text {
                visible: reglages.ecrans.length <= 1
                Layout.fillWidth: true
                text: Langue.t("Branche un vidéoprojecteur ou un second écran : il apparaîtra ici (recopie ou extension).")
                color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                wrapMode: Text.Wrap
            }
        }
    }
    function changerNuit(cle, v) {
        const n = Object.assign({ mode: "non", temperature: 4500, debut: "21:00", fin: "07:00" }, r("nuit", {}));
        n[cle] = v;
        const e = Object.assign({}, etat);
        e.reglages = Object.assign({}, e.reglages || {}, { nuit: n });
        etat = e;
        agir(["nuit", cle + "=" + v]);
    }
    function changerEcran(nom, args) {
        agir(["ecran", nom].concat(args), () => { reglages.lireEcrans(); });
    }
    function cyclerMode(m, sens) {
        const actuel = (m.reglage && m.reglage.mode) || (m.largeur + "x" + m.hauteur + "@" + m.frequence);
        let i = m.modes.indexOf(actuel);
        i = (i < 0 ? 0 : i + sens + m.modes.length) % m.modes.length;
        changerEcran(m.nom, ["mode=" + m.modes[i]]);
    }

    // ===================== Énergie =====================
    Component {
        id: vueEnergie
        ColumnLayout {
            spacing: 12
            Carte {
                Layout.fillWidth: true
                LigneInter {
                    titre: Langue.t("Rester éveillé")
                    aide: reglages.pastille && reglages.pastille.presentation ? Langue.t("Déjà bloqué : mode présentation (écran externe branché)") : Langue.t("Bloque la veille et l'extinction de l'écran jusqu'à ce que tu le coupes")
                    actif: !!(reglages.pastille && reglages.pastille.eveille)
                    onBascule: v => { if (reglages.pastille) reglages.pastille.eveille = v; }
                }
            }
            Carte {
                Layout.fillWidth: true
                LigneSegments {
                    titre: Langue.t("Éteindre l'écran après")
                    choix: [{ nom: "2 min", valeur: 120 }, { nom: "5 min", valeur: 300 }, { nom: "10 min", valeur: 600 }, { nom: Langue.t("Jamais"), valeur: 0 }]
                    valeur: reglages.r("veille.ecran", 300)
                    onChoisi: v => reglages.changerVeille("ecran", v)
                }
                LigneSegments {
                    titre: Langue.t("Verrouiller après")
                    choix: [{ nom: "5 min", valeur: 300 }, { nom: "10 min", valeur: 600 }, { nom: "30 min", valeur: 1800 }, { nom: Langue.t("Jamais"), valeur: 0 }]
                    valeur: reglages.r("veille.verrou", 600)
                    onChoisi: v => reglages.changerVeille("verrou", v)
                }
                LigneSegments {
                    titre: Langue.t("Mise en veille après")
                    choix: [{ nom: "10 min", valeur: 600 }, { nom: "20 min", valeur: 1200 }, { nom: "1 h", valeur: 3600 }, { nom: Langue.t("Jamais"), valeur: 0 }]
                    valeur: reglages.r("veille.suspension", 1200)
                    onChoisi: v => reglages.changerVeille("suspension", v)
                }
            }
            Carte {
                Layout.fillWidth: true
                LigneSegments {
                    titre: Langue.t("Quand on ferme le capot")
                    choix: [{ nom: Langue.t("Veille"), valeur: "veille" }, { nom: Langue.t("Verrouiller"), valeur: "verrou" }, { nom: Langue.t("Rien"), valeur: "rien" }]
                    valeur: reglages.energieEtat.capot
                    onChoisi: v => reglages.agir(["capot", v], () => reglages.lireEnergie(), Langue.t("Réglage du capot non appliqué (mot de passe refusé ?)."))
                }
                LigneSegments {
                    visible: (reglages.etat.energie || "") !== ""
                    titre: Langue.t("Mode d'énergie")
                    choix: [{ nom: Langue.t("Économie"), valeur: "power-saver" }, { nom: Langue.t("Équilibré"), valeur: "balanced" }, { nom: Langue.t("Performance"), valeur: "performance" }]
                    valeur: reglages.etat.energie || ""
                    onChoisi: v => reglages.agir(["energie", v], () => reglages.lireEtat(), Langue.t("Ce mode n'est pas disponible sur cet ordinateur."))
                }
                LigneInter {
                    visible: reglages.energieEtat.limiteDisponible
                    titre: Langue.t("Préserver la batterie")
                    aide: Langue.t("Arrête la charge à 80 % (le mot de passe est demandé)")
                    actif: reglages.energieEtat.limite !== null && reglages.energieEtat.limite < 100
                    onBascule: v => reglages.agir(["limite-charge", v ? 80 : 100], () => reglages.lireEnergie(), Langue.t("Limite de charge non appliquée."))
                }
            }
            Carte {
                Layout.fillWidth: true
                visible: reglages.batterie && reglages.batterie.isLaptopBattery
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        readonly property var b: reglages.batterie
                        text: b ? Langue.t("Batterie · ") + Math.round(b.percentage * 100) + " %" + (b.timeToEmpty > 0 ? Langue.t(" · environ ") + Math.floor(b.timeToEmpty / 3600) + " h " + String(Math.floor((b.timeToEmpty % 3600) / 60)).padStart(2, "0") : (b.timeToFull > 0 ? Langue.t(" · en charge") : "")) : ""
                        color: Theme.texte; font.family: Theme.police; font.pixelSize: 14
                    }
                    Rectangle {
                        implicitWidth: 120
                        implicitHeight: 8
                        radius: 4
                        color: Theme.voile(0.12)
                        Rectangle {
                            width: parent.width * (reglages.batterie ? reglages.batterie.percentage : 0)
                            height: parent.height
                            radius: 4
                            color: Theme.accent
                        }
                    }
                }
            }
        }
    }
    function changerVeille(cle, v) {
        const ve = Object.assign({ ecran: 300, verrou: 600, suspension: 1200 }, r("veille", {}));
        ve[cle] = v;
        const e = Object.assign({}, etat);
        e.reglages = Object.assign({}, e.reglages || {}, { veille: ve });
        etat = e;
        agir(["veille", ve.ecran, ve.verrou, ve.suspension]);
    }

    // ===================== Souris et clavier =====================
    Component {
        id: vueEntrees
        ColumnLayout {
            spacing: 12
            Carte {
                Layout.fillWidth: true
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: Langue.t("Vitesse du pointeur"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
                    Text {
                        readonly property real s: reglages.r("entrees.sensibilite", 0)
                        text: s === 0 ? "normale" : (s < 0 ? Langue.t("plus lente") : Langue.t("plus rapide"))
                        color: Theme.discret; font.family: Theme.police; font.pixelSize: 13
                    }
                }
                Curseur {
                    Layout.fillWidth: true
                    de: -1; a: 1; pas: 0.1
                    valeur: reglages.r("entrees.sensibilite", 0)
                    onLache: v => reglages.changerEntree("sensibilite", Math.round(v * 10) / 10)
                }
                LigneInter {
                    titre: Langue.t("Défilement naturel")
                    aide: Langue.t("Le contenu suit les doigts, comme sur un téléphone")
                    actif: reglages.r("entrees.defilementNaturel", true)
                    onBascule: v => reglages.changerEntree("defilementNaturel", v)
                }
                LigneInter {
                    titre: Langue.t("Toucher pour cliquer")
                    aide: Langue.t("Une tape sur le pavé tactile vaut un clic")
                    actif: reglages.r("entrees.tapClic", true)
                    onBascule: v => reglages.changerEntree("tapClic", v)
                }
            }
            Carte {
                Layout.fillWidth: true
                LigneSegments {
                    titre: Langue.t("Répétition des touches")
                    choix: [{ nom: Langue.t("Lente"), valeur: 25 }, { nom: Langue.t("Normale"), valeur: 35 }, { nom: Langue.t("Rapide"), valeur: 50 }]
                    valeur: reglages.r("entrees.vitesseRepetition", 35)
                    onChoisi: v => reglages.changerEntree("vitesseRepetition", v)
                }
                ColumnLayout {
                    id: colClavier
                    Layout.fillWidth: true
                    spacing: 8
                    property bool ajout: false
                    readonly property var noms: ({ "fr": Langue.t("Français (AZERTY)"), "fr(bepo)": Langue.t("Français (BÉPO)"), "fr(oss)": Langue.t("Français (variante)"), "us": Langue.t("Anglais (QWERTY)"), "us(intl)": Langue.t("Anglais international"), "gb": Langue.t("Anglais (Royaume-Uni)"), "de": Langue.t("Allemand"), "es": Langue.t("Espagnol"), "it": Langue.t("Italien"), "ch(fr)": Langue.t("Suisse romand"), "be": Langue.t("Belge"), "ca(fr)": Langue.t("Canadien français"), "ar": Langue.t("Arabe"), "ru": Langue.t("Russe") })
                    readonly property var actives: (reglages.r("entrees.dispositions", [{ code: "fr", variante: "" }])).map(d => d.code + (d.variante ? "(" + d.variante + ")" : ""))
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: Langue.t("Dispositions du clavier"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
                        Text { visible: colClavier.actives.length > 1; text: Langue.t("Alt + Maj pour changer"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12 }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: colClavier.actives
                            delegate: Bouton {
                                required property var modelData
                                required property int index
                                texte: (colClavier.noms[modelData] || modelData) + (colClavier.actives.length > 1 ? "  ×" : "")
                                onClic: if (colClavier.actives.length > 1) reglages.changerClavier(colClavier.actives.filter((x, i) => i !== index))
                            }
                        }
                        Bouton { texte: Langue.t("+ Ajouter"); onClic: colClavier.ajout = !colClavier.ajout }
                    }
                    Flow {
                        visible: colClavier.ajout
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: Object.keys(colClavier.noms).filter(k => !colClavier.actives.includes(k))
                            delegate: Bouton {
                                required property var modelData
                                texte: colClavier.noms[modelData]
                                onClic: { colClavier.ajout = false; reglages.changerClavier(colClavier.actives.concat([modelData])); }
                            }
                        }
                    }
                }
            }
            // Tous les raccourcis (defaults/foyer/raccourcis.json, vérifié contre raccourcis.lua)
            Repeater {
                model: reglages.raccourcis
                delegate: ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 6
                    Etiquette { texte: Langue.t(modelData.nom); Layout.topMargin: 6 }
                    Carte {
                        Layout.fillWidth: true
                        Repeater {
                            model: parent.parent.parent.modelData.raccourcis
                            delegate: RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 12
                                Text {
                                    Layout.fillWidth: true
                                    text: Langue.t(modelData.action)
                                    color: Theme.texte
                                    font.family: Theme.police
                                    font.pixelSize: 13
                                    wrapMode: Text.Wrap
                                }
                                Rectangle {
                                    implicitWidth: touchesTxt.implicitWidth + 14
                                    implicitHeight: 24
                                    radius: 6
                                    color: Theme.voile(0.06)
                                    border.width: 1
                                    border.color: Theme.trait
                                    Text {
                                        id: touchesTxt
                                        anchors.centerIn: parent
                                        text: Langue.t(parent.parent.modelData.touches)
                                        color: Theme.texte
                                        font.family: Theme.policeMono
                                        font.pixelSize: 12
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    function changerClavier(liste) {
        const en = Object.assign({}, r("entrees", {}));
        en.dispositions = liste.map(x => { const m = x.match(/^([a-z]+)(?:\(([\w-]+)\))?$/); return { code: m[1], variante: m[2] || "" }; });
        const e = Object.assign({}, etat);
        e.reglages = Object.assign({}, e.reglages || {}, { entrees: en });
        etat = e;
        agir(["entrees", "dispositions=" + liste.join(",")]);
    }
    function changerEntree(cle, v) {
        const en = Object.assign({}, r("entrees", {}));
        en[cle] = v;
        const e = Object.assign({}, etat);
        e.reglages = Object.assign({}, e.reglages || {}, { entrees: en });
        etat = e;
        agir(["entrees", cle + "=" + (typeof v === "boolean" ? (v ? 1 : 0) : v)]);
    }

    // ===================== Notifications =====================
    Component {
        id: vueNotifications
        ColumnLayout {
            spacing: 12
            Carte {
                Layout.fillWidth: true
                LigneInter {
                    titre: Langue.t("Ne pas déranger")
                    aide: Langue.t("Les notifications arrivent dans l'historique sans s'afficher (sauf les urgentes)")
                    actif: !!(reglages.pastille && reglages.pastille.nePasDeranger)
                    onBascule: v => { if (reglages.pastille) reglages.pastille.nePasDeranger = v; }
                }
                Ligne {
                    titre: Langue.t("Historique")
                    valeur: reglages.pastille ? (reglages.pastille.nonLues + Langue.t(" non lue") + (reglages.pastille.nonLues > 1 ? "s" : "")) : ""
                    bouton: Langue.t("Ouvrir")
                    onAction: {
                        reglages.fermer();
                        Quickshell.execDetached(["qs", "-c", "foyer", "ipc", "call", "pastille", "historique"]);
                    }
                }
                Ligne { titre: Langue.t("Durée d'affichage"); valeur: Langue.t("5 secondes") }
                Ligne { titre: Langue.t("Rappels de l'agenda"); valeur: Langue.t("15 minutes avant") }
            }
        }
    }

    // ===================== Thème =====================
    Component {
        id: vueTheme
        ColumnLayout {
            id: colTheme
            spacing: 12
            readonly property var liste: reglages.etat.theme ? reglages.etat.theme.liste : []
            readonly property string base: reglages.etat.theme ? reglages.etat.theme.base : "braise"
            Carte {
                Layout.fillWidth: true
                Etiquette { texte: Langue.t("Thème") }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: colTheme.liste
                        delegate: Rectangle {
                            id: carteTheme
                            required property var modelData
                            readonly property bool pris: modelData.id === colTheme.base
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 76
                            radius: 14
                            color: pris ? Theme.voile(0.08) : "transparent"
                            border.width: pris ? 2 : 1
                            border.color: pris ? modelData.accent : Theme.trait
                            Column {
                                anchors.centerIn: parent
                                spacing: 8
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 34; height: 34; radius: 17
                                    color: carteTheme.modelData.panneau
                                    border.width: 1
                                    border.color: Theme.voile(0.12)
                                    Rectangle { anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: carteTheme.modelData.accent }
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: carteTheme.modelData.nom
                                    color: Theme.texte; font.family: Theme.police; font.pixelSize: 12; font.weight: Font.Medium
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: reglages.changerTheme(["base=" + carteTheme.modelData.id])
                            }
                        }
                    }
                }
                Etiquette { texte: Langue.t("Couleur d'accent"); Layout.topMargin: 4 }
                Row {
                    spacing: 8
                    Repeater {
                        model: {
                            const a = String(Theme.v("couleurs.accent", "#e8875a"));
                            const t = (colTheme.liste || []).find(x => x.id === colTheme.base);
                            const ref = t ? t.accent : a;
                            const melange = (h, c, k) => {
                                const n = parseInt(h.slice(1), 16), m = parseInt(c.slice(1), 16);
                                const f = (s) => Math.round(((n >> s) & 255) * (1 - k) + ((m >> s) & 255) * k);
                                return "#" + [16, 8, 0].map(s => f(s).toString(16).padStart(2, "0")).join("");
                            };
                            return [ref, melange(ref, "#ffffff", 0.25), melange(ref, "#000000", 0.18), melange(ref, "#ffcc66", 0.35), melange(ref, "#ff5a7a", 0.3), melange(ref, "#5aa0ff", 0.3)];
                        }
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            readonly property bool pris: String(Theme.accent).toLowerCase().slice(-6) === String(modelData).slice(-6)
                            width: 30; height: 30; radius: 15
                            color: modelData
                            border.width: pris ? 3 : 0
                            border.color: Theme.texte
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: reglages.changerTheme([parent.index === 0 ? "couleurs.accent=null" : "couleurs.accent=" + JSON.stringify(parent.modelData)])
                            }
                        }
                    }
                }
            }
            Carte {
                Layout.fillWidth: true
                Etiquette { texte: Langue.t("Apparence") }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: Langue.t("Transparence du panneau"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
                    Text { text: Math.round((1 - Theme.v("transparence.panneau", 0.86)) * 100) + " %"; color: Theme.discret; font.family: Theme.police; font.pixelSize: 13 }
                }
                Curseur {
                    Layout.fillWidth: true
                    de: 0; a: 40
                    valeur: Math.round((1 - Theme.v("transparence.panneau", 0.86)) * 100)
                    onLache: v => reglages.changerTheme(["transparence.panneau=" + (1 - v / 100).toFixed(2)])
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: Langue.t("Arrondi"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
                    Text { text: Theme.arrondiPanneau + Langue.t(" px"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 13 }
                }
                Curseur {
                    Layout.fillWidth: true
                    de: 8; a: 36
                    valeur: Theme.arrondiPanneau
                    onLache: v => {
                        const k = v / 30;
                        reglages.changerTheme(["arrondis.panneau=" + Math.round(v), "arrondis.carte=" + Math.round(20 * k), "arrondis.ligne=" + Math.round(12 * k), "arrondis.fenetre=" + Math.round(12 * k)]);
                    }
                }
                LigneInter {
                    titre: Langue.t("Animations")
                    aide: Langue.t("Pastille, calendrier, transitions")
                    actif: Theme.animations
                    onBascule: v => reglages.changerTheme(["animations.actives=" + v])
                }
                LigneSegments {
                    titre: Langue.t("Fenêtres des bureaux")
                    aide: Langue.t("Mode par défaut ; chaque bureau se change dans le hub ou avec Super+T")
                    choix: [{ nom: Langue.t("Tuiles"), valeur: "tuiles" }, { nom: Langue.t("Flottantes"), valeur: "flottant" }]
                    valeur: reglages.modeBureaux
                    onChoisi: v => {
                        reglages.modeBureaux = v;
                        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-bureaux", "defaut", v]);
                    }
                }
                LigneInter {
                    titre: Langue.t("Profil économe")
                    aide: Langue.t("Moins d'effets, pour les ordinateurs modestes")
                    actif: Theme.eco
                    onBascule: v => reglages.changerTheme(["eco=" + (v ? 1 : 0)])
                }
            }
            Carte {
                Layout.fillWidth: true
                Etiquette { texte: Langue.t("Disposition du hub") }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 16
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        spacing: 10
                        LigneSegments {
                            titre: Langue.t("En-tête")
                            choix: [{ nom: Langue.t("Compacte"), valeur: "compacte" }, { nom: Langue.t("Ligne"), valeur: "ligne" }, { nom: Langue.t("Centrée"), valeur: "centree" }]
                            valeur: reglages.disposition.entete || "compacte"
                            onChoisi: v => reglages.changerDisposition("entete", v)
                        }
                        LigneSegments {
                            titre: Langue.t("Fenêtres")
                            choix: [{ nom: Langue.t("Titres"), valeur: "titres" }, { nom: Langue.t("Segments"), valeur: "segments" }, { nom: Langue.t("Badges"), valeur: "badges" }]
                            valeur: reglages.disposition.bureaux || "titres"
                            onChoisi: v => reglages.changerDisposition("bureaux", v)
                        }
                        LigneSegments {
                            titre: Langue.t("Égaliseur")
                            choix: [{ nom: Langue.t("Colonnes"), valeur: "colonnes" }, { nom: Langue.t("Aucun"), valeur: "aucun" }]
                            valeur: reglages.disposition.visualiseur || "colonnes"
                            onChoisi: v => reglages.changerDisposition("visualiseur", v)
                        }
                        LigneInter {
                            titre: Langue.t("Lecteur de musique")
                            aide: ""
                            actif: !reglages.disposition.widgets || reglages.disposition.widgets.musique !== false
                            onBascule: v => reglages.changerDisposition("widgets.musique", v ? 1 : 0)
                        }
                        LigneInter {
                            titre: Langue.t("Fenêtres ouvertes")
                            aide: ""
                            actif: !reglages.disposition.widgets || reglages.disposition.widgets.fenetres !== false
                            onBascule: v => reglages.changerDisposition("widgets.fenetres", v ? 1 : 0)
                        }
                        // Le reste (modules côte à côte, tailles, position) : mode édition
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            spacing: 10
                            Bouton {
                                texte: Langue.t("Modifier le hub…")
                                plein: true
                                onClic: Quickshell.execDetached(["qs", "-c", "foyer", "ipc", "call", "hub", "modifier"])
                            }
                            Text {
                                Layout.fillWidth: true
                                text: Langue.t("Glisser les modules, tailles, position (Super+Maj+E)")
                                wrapMode: Text.WordWrap
                                color: Theme.discret
                                font.family: Theme.police
                                font.pixelSize: 12
                            }
                        }
                    }
                    ColumnLayout {
                        Layout.alignment: Qt.AlignTop
                        spacing: 6
                        Etiquette { texte: Langue.t("Aperçu") }
                        ApercuHub {
                            entete: reglages.disposition.entete || "compacte"
                            bureaux: reglages.disposition.bureaux || "titres"
                            egaliseur: (reglages.disposition.visualiseur || "colonnes") === "colonnes"
                            musique: !reglages.disposition.widgets || reglages.disposition.widgets.musique !== false
                            fenetres: !reglages.disposition.widgets || reglages.disposition.widgets.fenetres !== false
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Bouton { texte: Langue.t("Revenir au thème d'origine"); onClic: reglages.changerTheme(["reinitialiser=1", "eco=0"]) }
            }
        }
    }
    function changerDisposition(cle, v) {
        const d = JSON.parse(JSON.stringify(disposition || {}));
        if (cle.startsWith("widgets.")) {
            d.widgets = d.widgets || {};
            d.widgets[cle.slice(8)] = !!v;
        } else {
            d[cle] = v;
        }
        disposition = d;      // l'aperçu suit tout de suite ; le hub relit le fichier
        agir(["disposition", cle + "=" + v]);
    }
    function changerTheme(args) {
        agir(["theme"].concat(args), () => reglages.lireEtat(), Langue.t("Le thème n'a pas pu être appliqué."));
    }

    // ===================== Accessibilité =====================
    Component {
        id: vueAccessibilite
        ColumnLayout {
            spacing: 12
            Carte {
                Layout.fillWidth: true
                LigneSegments {
                    titre: Langue.t("Taille du texte des applications")
                    choix: [{ nom: Langue.t("Petit"), valeur: 10 }, { nom: Langue.t("Normal"), valeur: 11 }, { nom: Langue.t("Grand"), valeur: 13 }, { nom: Langue.t("Très grand"), valeur: 15 }]
                    valeur: Theme.v("police.taille", 11)
                    onChoisi: v => reglages.changerTheme(["police.taille=" + v])
                }
                LigneSegments {
                    titre: Langue.t("Taille de tout l'affichage")
                    choix: [{ nom: Langue.t("Auto"), valeur: "auto" }, { nom: "100 %", valeur: 1 }, { nom: "125 %", valeur: 1.25 }, { nom: "150 %", valeur: 1.5 }, { nom: "200 %", valeur: 2 }]
                    valeur: reglages.r("ecran.echelle", "auto")
                    onChoisi: v => reglages.agir(["entrees", "echelle=" + v], () => reglages.lireEtat())
                }
                LigneInter {
                    titre: Langue.t("Réduire les animations")
                    aide: Langue.t("Tout apparaît sans mouvement")
                    actif: !Theme.animations
                    onBascule: v => reglages.changerTheme(["animations.actives=" + !v])
                }
                LigneInter {
                    titre: Langue.t("Panneaux opaques")
                    aide: Langue.t("Plus de contraste : le fond ne transparaît plus")
                    actif: Theme.v("transparence.panneau", 0.86) >= 0.99
                    onBascule: v => reglages.changerTheme(["transparence.panneau=" + (v ? "1" : "null")])
                }
            }
        }
    }

    // ===================== Confidentialité =====================
    Component {
        id: vueConfidentialite
        ColumnLayout {
            spacing: 12
            Carte {
                Layout.fillWidth: true
                LigneInter {
                    titre: Langue.t("Se souvenir des fichiers récents")
                    aide: Langue.t("Liste des derniers fichiers ouverts dans les applications")
                    actif: reglages.etat.confidentialite ? reglages.etat.confidentialite.recents : true
                    onBascule: v => reglages.agir(["confidentialite", "recents=" + (v ? 1 : 0)], () => reglages.lireEtat())
                }
                LigneInter {
                    titre: Langue.t("Vider la corbeille automatiquement")
                    aide: Langue.t("Les fichiers de plus de 30 jours sont supprimés")
                    actif: reglages.etat.confidentialite ? reglages.etat.confidentialite.corbeille : false
                    onBascule: v => reglages.agir(["confidentialite", "corbeille=" + (v ? 1 : 0)], () => reglages.lireEtat())
                }
                Ligne {
                    titre: Langue.t("Historique du presse-papier")
                    valeur: Langue.t("Vidé à chaque ouverture de session")
                    bouton: Langue.t("Vider maintenant")
                    onAction: reglages.agir(["confidentialite", "presse-papier=1"])
                }
                Ligne {
                    titre: Langue.t("Micro, caméra, partage d'écran")
                    valeur: Langue.t("Signalés par la pastille dès qu'ils servent")
                }
            }
            // DNS : qui voit les sites que tu visites
            Carte {
                Layout.fillWidth: true
                Etiquette { texte: Langue.t("Noms des sites (DNS)") }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    color: Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 12
                    text: Langue.t("Souple : chiffré vers Quad9 quand le réseau le permet, sinon en clair, Internet ne coupe jamais. Strict : toujours chiffré, mais plus rien ne marche si le réseau le bloque. Réseau : celui de la box ou du Wi-Fi, utile pour les Wi-Fi d'hôtel ou de gare à page de connexion.")
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    readonly property string mode: reglages.etat.confidentialite ? (reglages.etat.confidentialite.dns || "souple") : "souple"
                    Repeater {
                        model: [["souple", Langue.t("Souple")], ["strict", Langue.t("Strict")], ["reseau", Langue.t("Réseau")]]
                        delegate: Bouton {
                            required property var modelData
                            Layout.fillWidth: true
                            texte: modelData[1]
                            plein: parent.mode === modelData[0]
                            onClic: reglages.agir(["confidentialite", "dns=" + modelData[0]], () => reglages.lireEtat(), Langue.t("Changement refusé."))
                        }
                    }
                }
            }
        }
    }

    // ===================== Applications par défaut =====================
    Component {
        id: vueDefauts
        ColumnLayout {
            id: colDefauts
            spacing: 6
            property string ouvert: ""
            readonly property var genres: [
                { cle: "navigateur", nom: Langue.t("Navigateur web"), cat: ["WebBrowser"] },
                { cle: "courriel", nom: Langue.t("Courriel"), cat: ["Email"] },
                { cle: "fichiers", nom: Langue.t("Fichiers"), cat: ["FileManager"] },
                { cle: "pdf", nom: Langue.t("Documents PDF"), cat: ["Viewer", "Office"] },
                { cle: "images", nom: Langue.t("Images"), cat: ["Graphics", "Viewer"] },
                { cle: "musique", nom: Langue.t("Musique"), cat: ["Audio", "Music"] },
                { cle: "video", nom: Langue.t("Vidéos"), cat: ["Video"] }
            ]
            Etiquette { texte: Langue.t("Par défaut") }
            Repeater {
                model: colDefauts.genres
                delegate: Rectangle {
                    id: genre
                    required property var modelData
                    readonly property bool deplie: colDefauts.ouvert === modelData.cle
                    readonly property var candidats: DesktopEntries.applications.values.filter(e => !e.noDisplay && (e.categories || []).some(c => genre.modelData.cat.includes(c)))
                    Layout.fillWidth: true
                    implicitHeight: 46 + (deplie ? choixApps.implicitHeight + 8 : 0)
                    radius: 14
                    color: deplie ? Theme.voile(0.07) : Theme.voile(0.045)
                    RowLayout {
                        x: 14; width: parent.width - 28; height: 46
                        Text { text: genre.modelData.nom; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
                        Text {
                            text: reglages.nomAppli(reglages.etat.defauts ? reglages.etat.defauts[genre.modelData.cle] : "")
                            color: Theme.discret; font.family: Theme.police; font.pixelSize: 13
                        }
                        Text { text: genre.deplie ? "⌃" : "⌄"; color: Theme.discret; font.pixelSize: 13 }
                    }
                    MouseArea {
                        width: parent.width; height: 46
                        cursorShape: Qt.PointingHandCursor
                        onClicked: colDefauts.ouvert = genre.deplie ? "" : genre.modelData.cle
                    }
                    Flow {
                        id: choixApps
                        visible: genre.deplie
                        x: 14; y: 46; width: parent.width - 28
                        spacing: 6
                        Repeater {
                            model: genre.candidats
                            delegate: Bouton {
                                required property var modelData
                                texte: modelData.name
                                onClic: {
                                    colDefauts.ouvert = "";
                                    reglages.agir(["defaut", genre.modelData.cle, modelData.id + ".desktop"], () => reglages.lireEtat());
                                }
                            }
                        }
                        Text {
                            visible: genre.candidats.length === 0
                            text: Langue.t("Aucune application installée pour ça.")
                            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                        }
                    }
                }
            }

            Etiquette { texte: Langue.t("Au démarrage de la session"); Layout.topMargin: 10 }
            Text {
                visible: reglages.demarrage.length === 0
                text: Langue.t("Aucune application ne s'ouvre toute seule.")
                color: Theme.discret; font.family: Theme.police; font.pixelSize: 13
            }
            Repeater {
                model: reglages.demarrage
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 44
                    radius: 14
                    color: Theme.voile(0.045)
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 8
                        Text { text: parent.parent.modelData.nom; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
                        Bouton {
                            texte: Langue.t("Retirer")
                            onClic: reglages.agir(["demarrage", "retirer", parent.parent.modelData.id], () => reglages.lireDemarrage())
                        }
                    }
                }
            }
            ColumnLayout {
                id: ajoutDemarrage
                Layout.fillWidth: true
                spacing: 6
                property bool ouvert: false
                Bouton { texte: ajoutDemarrage.ouvert ? Langue.t("Fermer la liste") : Langue.t("+ Ouvrir une application au démarrage"); onClic: ajoutDemarrage.ouvert = !ajoutDemarrage.ouvert }
                Flow {
                    visible: ajoutDemarrage.ouvert
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: ajoutDemarrage.ouvert ? DesktopEntries.applications.values.filter(e => !e.noDisplay && !reglages.demarrage.some(d => d.id === e.id)).sort((x, y) => x.name.localeCompare(y.name)) : []
                        delegate: Bouton {
                            required property var modelData
                            texte: modelData.name
                            onClic: { ajoutDemarrage.ouvert = false; reglages.agir(["demarrage", "ajouter", modelData.id], () => reglages.lireDemarrage(), Langue.t("Impossible d'ajouter cette application.")); }
                        }
                    }
                }
            }

            // --- Applis web : un site dans sa propre fenêtre, comme une appli ---
            Etiquette { texte: Langue.t("Applis web"); Layout.topMargin: 10 }
            Text {
                Layout.fillWidth: true
                text: Langue.t("Un site (messagerie, Office, outil de travail…) ouvert dans sa propre fenêtre, sans onglets ni barre d'adresse, avec son icône dans le hub, la recherche et Alt+Tab. Sa connexion est gardée à part de ton navigateur.")
                wrapMode: Text.WordWrap
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 12
            }
            Repeater {
                model: reglages.webapps
                delegate: Carte {
                    required property var modelData
                    Layout.fillWidth: true
                    Ligne {
                        titre: modelData.nom
                        valeur: modelData.url.replace(/^https?:\/\//, "").replace(/\/$/, "")
                        bouton: Langue.t("Retirer")
                        onAction: reglages.agirCmd([reglages.outilWeb, "retirer", modelData.id], () => reglages.lireWebapps())
                    }
                }
            }
            Carte {
                id: ajoutWeb
                Layout.fillWidth: true
                property string aide: Langue.t("Choisis un modèle ou tape un nom et une adresse")
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: reglages.modelesWeb
                        delegate: Bouton {
                            required property var modelData
                            texte: modelData.nom
                            onClic: {
                                champNomWeb.text = modelData.nom;
                                champUrlWeb.text = modelData.url;
                                ajoutWeb.aide = Langue.t(modelData.aide);
                                champUrlWeb.forceActiveFocus();
                            }
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    ChampWeb { id: champNomWeb; Layout.preferredWidth: 150; indication: Langue.t("Nom") }
                    ChampWeb { id: champUrlWeb; Layout.fillWidth: true; indication: Langue.t("Adresse (https://…)") }
                    Bouton {
                        texte: Langue.t("Ajouter")
                        plein: champNomWeb.text.trim() !== "" && champUrlWeb.text.trim() !== ""
                        onClic: {
                            if (champNomWeb.text.trim() === "" || champUrlWeb.text.trim() === "")
                                return;
                            reglages.agirCmd([reglages.outilWeb, "ajouter", champNomWeb.text.trim(), champUrlWeb.text.trim()], () => reglages.lireWebapps());
                            champNomWeb.text = "";
                            champUrlWeb.text = "";
                            ajoutWeb.aide = Langue.t("Ajoutée : elle apparaît dans la recherche du hub.");
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: ajoutWeb.aide
                    wrapMode: Text.WordWrap
                    color: Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 12
                }
            }
        }
    }
    component ChampWeb: TextField {
        property string indication
        placeholderText: indication
        placeholderTextColor: Theme.discret
        color: Theme.texte
        font.family: Theme.police
        font.pixelSize: 13
        implicitHeight: 36
        leftPadding: 10
        background: Rectangle {
            radius: 10
            color: Theme.voile(0.06)
            border.width: parent.activeFocus ? 2 : 1
            border.color: parent.activeFocus ? Theme.accent : Theme.trait
        }
    }

    // ===================== Agendas =====================
    Component {
        id: vueAgendas
        ColumnLayout {
            spacing: 8
            Repeater {
                model: reglages.agendas
                delegate: Rectangle {
                    id: ligneAg
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 52
                    radius: 16
                    color: Theme.voile(0.045)
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 10
                        spacing: 12
                        Rectangle { implicitWidth: 12; implicitHeight: 12; radius: 6; color: ligneAg.modelData.couleur || Theme.accent }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text { text: ligneAg.modelData.nom; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; font.weight: Font.Medium }
                            Text {
                                readonly property var m: ligneAg.modelData
                                text: m.source + (m.modifiable ? "" : Langue.t(" · lecture seule"))
                                color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                            }
                        }
                        Bouton {
                            visible: !!ligneAg.modelData.branchement
                            texte: Langue.t("Débrancher")
                            onClic: reglages.agirCmd([reglages.outilAgenda, "retirer", ligneAg.modelData.branchement], () => reglages.lireAgendas())
                        }
                    }
                }
            }
            RowLayout {
                Layout.topMargin: 4
                Bouton {
                    texte: Langue.t("Brancher un agenda")
                    plein: true
                    onClic: reglages.terminal(Langue.t("Brancher un agenda"), ["foyer", "agenda", "brancher"])
                }
                Bouton {
                    texte: Langue.t("Synchroniser maintenant")
                    onClic: reglages.agirCmd([reglages.outilAgenda, "synchroniser", "--silencieux"], () => reglages.lireAgendas())
                }
            }
            Text {
                Layout.fillWidth: true
                text: Langue.t("Lien iCal (emploi du temps de l'école ou du travail, agenda partagé) : lecture seule. Compte CalDAV (Nextcloud, Google, iCloud, Infomaniak…) : lecture et écriture. Mise à jour toutes les 15 minutes.")
                color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                wrapMode: Text.Wrap
            }
        }
    }

    // ===================== Système =====================
    Component {
        id: vueSysteme
        ColumnLayout {
            spacing: 10
            Carte {
                Layout.fillWidth: true
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "Foyer " + (reglages.etat.foyer ? reglages.etat.foyer.version : ""); color: Theme.texte; font.family: Theme.police; font.pixelSize: 16; font.weight: Font.DemiBold }
                        Text { text: Langue.t("Mises à jour avec instantané Btrfs avant chaque changement"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12 }
                    }
                    Bouton { texte: Langue.t("Version précédente"); onClic: reglages.terminal("Foyer", ["foyer", "rollback"]) }
                    Bouton {
                        texte: reglages.pastille && reglages.pastille.majDispo > 0 ? Langue.t("Mettre à jour (") + reglages.pastille.majDispo + ")" : Langue.t("Mettre à jour")
                        plein: true
                        onClic: { if (reglages.pastille) reglages.pastille.mettreAJour(); reglages.fermer(); }
                    }
                }
            }
            Carte {
                id: carteDisque
                Layout.fillWidth: true
                readonly property var d: reglages.stockage || reglages.etat.disque || { utilise: 0, total: 1 }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: Langue.t("Espace disque"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
                    Text { text: reglages.octets(carteDisque.d.utilise) + Langue.t(" sur ") + reglages.octets(carteDisque.d.total); color: Theme.discret; font.family: Theme.police; font.pixelSize: 13 }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 8
                    radius: 4
                    color: Theme.voile(0.12)
                    Rectangle { width: parent.width * Math.min(1, carteDisque.d.utilise / Math.max(1, carteDisque.d.total)); height: 8; radius: 4; color: Theme.accent }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    visible: !!reglages.stockage
                    Repeater {
                        model: reglages.stockage ? reglages.stockage.dossiers.filter(x => x.taille > 50e6).slice(0, 5).concat(reglages.stockage.caches > 100e6 ? [{ nom: Langue.t("Caches"), taille: reglages.stockage.caches }] : []) : []
                        delegate: Rectangle {
                            required property var modelData
                            implicitWidth: texteDossier.implicitWidth + 18
                            implicitHeight: 24
                            radius: 12
                            color: Theme.voile(0.07)
                            Text {
                                id: texteDossier
                                anchors.centerIn: parent
                                text: parent.modelData.nom + " · " + reglages.octets(parent.modelData.taille)
                                color: Theme.texte; font.family: Theme.police; font.pixelSize: 12
                            }
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text {
                        Layout.fillWidth: true
                        text: reglages.stockage ? reglages.octets(reglages.stockage.libre) + Langue.t(" libres") : ""
                        color: reglages.stockage && reglages.stockage.libre < 6e9 ? Theme.accentTexte : Theme.discret
                        font.family: Theme.police; font.pixelSize: 12
                    }
                    Bouton {
                        texte: Langue.t("Libérer de la place")
                        onClic: reglages.agir(["nettoyer"], () => { reglages.message = Langue.t("Caches vidés."); reglages.lireStockage(); }, () => reglages.message = Langue.t("Nettoyage interrompu."))
                    }
                    Bouton {
                        texte: Langue.t("Analyser")
                        onClic: { Quickshell.execDetached(["uwsm", "app", "--", "baobab"]); reglages.fermer(); }
                    }
                }
            }
            Etiquette { texte: Langue.t("Sauvegarde et téléphone"); Layout.topMargin: 6 }
            Carte {
                Layout.fillWidth: true
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: Langue.t("Sauvegarde de tes fichiers"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
                        Text { Layout.fillWidth: true; text: Langue.t("Sur une clé ou un disque USB, chiffrée, automatique (Déjà Dup). Les instantanés ne protègent pas d'une panne du disque."); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12; wrapMode: Text.Wrap }
                    }
                    Bouton { texte: Langue.t("Ouvrir"); onClic: { Quickshell.execDetached(["uwsm", "app", "--", "deja-dup"]); reglages.fermer(); } }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: Langue.t("Téléphone (KDE Connect)"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
                        Text { Layout.fillWidth: true; text: Langue.t("Fichiers, notifications et presse-papiers avec ton Android (appli KDE Connect), sur le même Wi-Fi."); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12; wrapMode: Text.Wrap }
                    }
                    Bouton { texte: Langue.t("Associer"); onClic: { Quickshell.execDetached(["uwsm", "app", "--", "kdeconnect-app"]); reglages.fermer(); } }
                }
            }
            Carte {
                Layout.fillWidth: true
                LigneInter {
                    titre: Langue.t("Date et heure automatiques")
                    aide: Langue.t("Fuseau : ") + (reglages.etat.heure ? reglages.etat.heure.fuseau : "")
                    actif: reglages.etat.heure ? reglages.etat.heure.auto : true
                    onBascule: v => reglages.agir(["heure", v ? 1 : 0], () => reglages.lireEtat())
                }
            }
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 10
                columnSpacing: 10
                Repeater {
                    model: {
                        const p = reglages.etat.pc || {};
                        return [[Langue.t("Ordinateur"), ((p.fabricant || "") + " " + (p.modele || "")).trim() || "—"], [Langue.t("Processeur"), p.processeur || "—"],
                                [Langue.t("Mémoire"), reglages.octets(p.memoire)], [Langue.t("Graphismes"), Theme.eco ? Langue.t("Profil économe") : Langue.t("Profil normal")], [Langue.t("Noyau Linux"), p.noyau || "—"]];
                    }
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: 58
                        radius: 14
                        color: Theme.voile(0.045)
                        Column {
                            x: 14; anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 28
                            spacing: 2
                            Text { text: parent.parent.modelData[0]; color: Theme.discret; font.family: Theme.police; font.pixelSize: 12 }
                            Text { width: parent.width; text: parent.parent.modelData[1]; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; elide: Text.ElideRight }
                        }
                    }
                }
            }
            // Ouverture de session : écran de connexion, directe, console
            Etiquette { texte: Langue.t("Ouverture de session"); Layout.topMargin: 6 }
            Carte {
                Layout.fillWidth: true
                Component.onCompleted: reglages.lireSession()
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: [["graphique", Langue.t("Écran de connexion")], ["directe", Langue.t("Directe")], ["console", Langue.t("Console")]]
                        delegate: Bouton {
                            required property var modelData
                            texte: modelData[1]
                            plein: (reglages.session.connexion || "graphique") === modelData[0]
                            actif: modelData[0] !== "directe" || reglages.session.chiffre === true
                            onClic: if ((reglages.session.connexion || "graphique") !== modelData[0])
                                reglages.terminalGarde(Langue.t("Ouverture de session"), ["foyer", "connexion", modelData[0]])
                        }
                    }
                    Item { Layout.fillWidth: true }
                }
                Text {
                    Layout.fillWidth: true
                    text: ({
                        graphique: Langue.t("Écran de connexion : nom et mot de passe à chaque démarrage."),
                        directe: Langue.t("Directe : la session s'ouvre après la phrase de passe du disque, sans second mot de passe. L'écran de verrouillage protège ensuite la session."),
                        console: Langue.t("Console : connexion en mode texte, pour dépanner. La session graphique se lance à la main.")
                    })[reglages.session.connexion || "graphique"] + (reglages.session.chiffre === false ? Langue.t(" « Directe » n'est possible qu'avec un disque chiffré.") : "")
                    color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                    wrapMode: Text.Wrap
                }
                Text {
                    Layout.fillWidth: true
                    text: Langue.t("Le changement demande ton mot de passe et prend effet au prochain démarrage.")
                    color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                    wrapMode: Text.Wrap
                }
            }
            // Filet de sécurité du démarrage (modules/85-secours.sh)
            Etiquette { texte: Langue.t("Démarrage de secours"); Layout.topMargin: 6 }
            Carte {
                Layout.fillWidth: true
                Ligne {
                    titre: Langue.t("Image du dernier démarrage réussi")
                    valeur: reglages.session.secoursDemarre ? Langue.t("⚠ démarré dessus : l'image normale n'a pas démarré")
                          : (reglages.session.secoursGarde ? Langue.t("gardée le ") + new Date(reglages.session.secoursGarde * 1000).toLocaleDateString(Qt.locale(Langue.locale), "d MMM yyyy")
                          : (reglages.session.secoursActif ? Langue.t("pas encore gardée") : Langue.t("pas en place")))
                }
                Text {
                    Layout.fillWidth: true
                    text: reglages.session.secoursDemarre
                          ? Langue.t("Lance « Vérifier le système » : il indique comment réparer l'image normale.")
                          : Langue.t("Si une mise à jour empêche de démarrer, le menu de démarrage s'affiche tout seul et propose « Foyer — dernier démarrage réussi ».")
                    color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                    wrapMode: Text.Wrap
                }
            }
            // Entretien : commandes de diagnostic, dans un terminal qui reste ouvert
            Etiquette { texte: Langue.t("Entretien"); Layout.topMargin: 6 }
            Carte {
                Layout.fillWidth: true
                Ligne {
                    titre: Langue.t("Vérifier le système")
                    valeur: Langue.t("Démarrage, connexion, services, réseau")
                    bouton: Langue.t("Vérifier")
                    onAction: reglages.terminalGarde(Langue.t("Vérifier le système"), ["foyer", "verifier"])
                }
                Ligne {
                    titre: Langue.t("Mesurer la réactivité")
                    valeur: Langue.t("Hub, applications, mémoire, démarrage")
                    bouton: Langue.t("Mesurer")
                    onAction: reglages.terminalGarde(Langue.t("Mesurer la réactivité"), ["foyer", "mesure"])
                }
                Ligne {
                    titre: Langue.t("Redémarrer le hub")
                    valeur: Langue.t("S'il est figé ou n'affiche plus quelque chose")
                    bouton: Langue.t("Redémarrer")
                    // Le service systemd relance le hub (la commande part du hub lui-même : elle
                    // doit confier le redémarrage à systemd, pas tuer le hub puis le relancer).
                    onAction: { reglages.fermer(); Quickshell.execDetached(["sh", "-c", "systemctl --user restart foyer-hub.service || systemd-run --user --quiet --collect foyer hub"]); }
                }
            }
            Etiquette { texte: Langue.t("Instantanés Btrfs"); Layout.topMargin: 6 }
            Carte {
                Layout.fillWidth: true
                Text {
                    visible: !reglages.instantanes.disponible
                    Layout.fillWidth: true
                    text: Langue.t("Instantanés non disponibles (système de fichiers autre que Btrfs, ou accès pas encore donné : lance foyer update).")
                    color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                    wrapMode: Text.Wrap
                }
                Text {
                    visible: reglages.instantanes.disponible
                    Layout.fillWidth: true
                    text: Langue.t("Un état du système est gardé avant et après chaque installation. Pour revenir en arrière, redémarre et choisis l'instantané dans le menu de démarrage ; pour récupérer un fichier, parcours-le.")
                    color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                    wrapMode: Text.Wrap
                }
                Repeater {
                    model: reglages.instantanes.liste.slice(0, 8)
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 10
                        Text { text: Langue.t("n° ") + modelData.numero; color: Theme.discret; font.family: Theme.police; font.pixelSize: 12; Layout.preferredWidth: 44 }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text { Layout.fillWidth: true; text: modelData.description || Langue.t("Instantané"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 13; elide: Text.ElideRight }
                            Text { text: modelData.date; color: Theme.discret; font.family: Theme.police; font.pixelSize: 11 }
                        }
                        Bouton {
                            texte: Langue.t("Parcourir")
                            onClic: { Quickshell.execDetached(["xdg-open", "/.snapshots/" + parent.modelData.numero + "/snapshot"]); reglages.fermer(); }
                        }
                    }
                }
                RowLayout {
                    visible: reglages.instantanes.disponible
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    Bouton { texte: Langue.t("Créer un instantané maintenant"); onClic: reglages.agir(["instantanes", "creer"], () => reglages.lireInstantanes(), Langue.t("Instantané non créé.")) }
                }
            }
            Lien {
                texte: Langue.t("Imprimantes…")
                onClic: { Qt.openUrlExternally("http://localhost:631"); reglages.fermer(); }
            }
        }
    }

    // --- Petits éléments réutilisés ----------------------------------------------------
    component Etiquette: Text {
        property string texte
        text: texte.toUpperCase()
        color: Theme.discret
        font.family: Theme.police
        font.pixelSize: 11
        font.weight: Font.DemiBold
        font.letterSpacing: 1.8
    }
    component Carte: Rectangle {
        default property alias contenu: colonne.data
        implicitHeight: colonne.implicitHeight + 28
        radius: 18
        color: Theme.voile(0.045)
        ColumnLayout {
            id: colonne
            x: 14
            y: 14
            width: parent.width - 28
            spacing: 10
        }
    }
    component Ligne: RowLayout {
        id: ligne
        property string titre
        property string valeur
        property string bouton
        signal action
        Layout.fillWidth: true
        implicitHeight: 34
        spacing: 12
        Text { text: ligne.titre; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: ligne.valeur
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 13
            elide: Text.ElideRight
        }
        Bouton {
            visible: ligne.bouton !== ""
            texte: ligne.bouton
            onClic: ligne.action()
        }
    }
    component LigneInter: RowLayout {
        id: li
        property string titre
        property string aide
        property bool actif
        signal bascule(bool valeur)
        Layout.fillWidth: true
        spacing: 12
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text { text: li.titre; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
            Text { visible: li.aide !== ""; Layout.fillWidth: true; text: li.aide; color: Theme.discret; font.family: Theme.police; font.pixelSize: 12; wrapMode: Text.Wrap }
        }
        Interrupteur { actif: li.actif; onBascule: v => li.bascule(v) }
    }
    component LigneSegments: RowLayout {
        id: ls
        property string titre
        property string aide: ""
        property var choix: []
        property var valeur
        signal choisi(var valeur)
        Layout.fillWidth: true
        spacing: 12
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text { Layout.fillWidth: true; text: ls.titre; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; wrapMode: Text.Wrap }
            Text { visible: ls.aide !== ""; Layout.fillWidth: true; text: ls.aide; color: Theme.discret; font.family: Theme.police; font.pixelSize: 12; wrapMode: Text.Wrap }
        }
        Segments { choix: ls.choix; valeur: ls.valeur; onChoisi: v => ls.choisi(v) }
    }
    component ChoixRadio: Rectangle {
        id: radio
        property string texte
        property bool pris
        signal clic
        Layout.fillWidth: true
        implicitHeight: 36
        radius: 10
        color: pris ? Theme.voile(0.07) : (zoneRadio.containsMouse ? Theme.voile(0.04) : "transparent")
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 10
            Rectangle {
                implicitWidth: 14; implicitHeight: 14; radius: 7
                color: radio.pris ? Theme.accent : "transparent"
                border.width: 2
                border.color: radio.pris ? Theme.accent : Qt.rgba(Theme.texte.r, Theme.texte.g, Theme.texte.b, 0.35)
            }
            Text { Layout.fillWidth: true; text: radio.texte; color: Theme.texte; font.family: Theme.police; font.pixelSize: 13; elide: Text.ElideRight }
        }
        MouseArea { id: zoneRadio; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: radio.clic() }
    }
    component Lien: Text {
        id: lien
        property string texte
        signal clic
        text: texte
        color: Theme.accent
        font.family: Theme.police
        font.pixelSize: 13
        font.weight: Font.Medium
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: lien.clic() }
    }
}
