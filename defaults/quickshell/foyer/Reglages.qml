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
    // Pour les rubriques (Rubrique*.qml) : « reglages: reglages » viserait leur propre propriété
    readonly property var soi: reglages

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
    Commande { id: pSession; nom: "réglages : session"; commande: [reglages.outil, "session"]; onResultat: d => reglages.session = d }
    function lireSession() { pSession.lancer(); }
    // Commande longue dans un terminal qui reste ouvert à la fin (pour lire le résultat)
    function terminalGarde(titre, commande) {
        Quickshell.execDetached([Foyer.lanceur, "--", "foot", "--hold", "-T", titre].concat(commande));
        fermer();
    }

    readonly property var titres: ({
        accueil: Langue.t("Réglages"), compte: Langue.t("Compte"), wifi: Langue.t("Réseau"), bluetooth: "Bluetooth", son: Langue.t("Son"),
        ecrans: Langue.t("Écrans"), energie: Langue.t("Énergie"), entrees: Langue.t("Souris et clavier"), notifications: Langue.t("Notifications"),
        fond: Langue.t("Fond d'écran et ambiance"), theme: Langue.t("Apparence"), hub: Langue.t("Hub et bureaux"),
        accessibilite: Langue.t("Accessibilité"), confidentialite: Langue.t("Confidentialité"), applications: Langue.t("Applications"),
        agendas: Langue.t("Agendas"), imprimantes: Langue.t("Imprimantes"), telephone: Langue.t("Téléphone et sauvegarde"),
        stockage: Langue.t("Stockage"), langue: Langue.t("Langue, heure et clavier"), maj: Langue.t("Mises à jour et restauration"),
        systeme: Langue.t("À propos")
    })
    // Page d'accueil : des blocs, comme Android et macOS (titre + rubriques)
    readonly property var blocs: [
        { titre: Langue.t("Connexions"), rubriques: ["wifi", "bluetooth"] },
        { titre: Langue.t("Appareils"), rubriques: ["ecrans", "son", "entrees", "imprimantes", "telephone"] },
        { titre: Langue.t("Personnalisation"), rubriques: ["fond", "theme", "hub", "notifications"] },
        { titre: Langue.t("Vie privée et compte"), rubriques: ["confidentialite", "agendas", "applications"] },
        { titre: Langue.t("Système"), rubriques: ["energie", "stockage", "langue", "maj", "accessibilite", "systeme"] }
    ]
    // Icônes au trait (24×24) : Icones.js
    readonly property var icones: Object.assign({}, Icones.reglages, { systeme: Icones.reglages.apropos })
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
        if (p === "maj") lireInstantanes();
        if (p === "stockage") lireStockage();
        if (p === "systeme") pApropos.lancer();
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
    function lireEtat() { pEtat.lancer(); }
    function lireWifi() { pWifi.lancer(); }
    function lireBt(chercher) {
        btRecherche = chercher;
        pBt.lancer(chercher ? ["chercher"] : []);
    }
    function lireLum() { pLum.lancer(); }
    function lireImages() { pImages.lancer(); }
    function lireEcrans() { pEcrans.lancer(); }
    function lireEnergie() { pEnergie.lancer(); }
    function lireDemarrage() { pDemarrage.lancer(); lireWebapps(); }
    // Applis web (foyer-webapp)
    readonly property string outilWeb: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-webapp"
    property var webapps: []
    property var modelesWeb: []
    function lireWebapps() { pWeb.lancer(); if (!modelesWeb.length) pModelesWeb.lancer(); }
    function lireInstantanes() { pInstantanes.lancer(); }
    function lireStockage() { pStockage.lancer(); }
    function lireImpression() { pImpression.lancer(); }
    function lireAgendas() {
        const d = new Date();
        pAgendas.lancer(["mois", d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0")]);
    }
    property int screenpad: -1            // luminosité du ScreenPad ASUS (-1 : pas de ScreenPad)
    function json(texte, defaut) {
        try { return JSON.parse(texte); } catch (e) { return defaut; }
    }
    // Lectures (Commande.qml : délai maximal, pas de doublon, erreurs au journal)
    Commande { id: pEtat; nom: "réglages : état"; commande: [reglages.outil, "etat"]; onResultat: d => reglages.etat = d }
    Commande { id: pWifi; nom: "réglages : wi-fi"; delai: 30000; commande: [reglages.outil, "wifi"]; onResultat: d => reglages.wifi = d }
    Commande {
        id: pBt
        nom: "réglages : bluetooth"
        delai: 30000
        commande: [reglages.outil, "bt"]
        onResultat: d => { reglages.bt = d; reglages.btRecherche = false; }
        onEchec: reglages.btRecherche = false
    }
    Commande {
        id: pLum
        nom: "réglages : luminosité"
        commande: [reglages.outil, "luminosite"]
        onResultat: d => { reglages.lum = d.valeur; reglages.lumDispo = d.disponible; reglages.screenpad = d.screenpad === undefined ? -1 : d.screenpad; }
    }
    // Raccourcis changés (foyer-reglages raccourci) : { "SUPER + W": "SUPER + G" }
    property var raccourcisPerso: ({})
    FileView {
        path: reglages.home + "/.config/foyer/raccourcis-perso.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { reglages.raccourcisPerso = JSON.parse(text()); } catch (e) { reglages.raccourcisPerso = {}; } }
        onLoadFailed: reglages.raccourcisPerso = {}
    }
    // Combinaison Hyprland → texte lisible (« SUPER + SHIFT + T » → « Super + Maj + T »)
    function touchesLisibles(bind) {
        const noms = { SUPER: "Super", CTRL: "Ctrl", ALT: "Alt", SHIFT: Langue.t("Maj"), SPACE: Langue.t("Espace"), RETURN: Langue.t("Entrée"),
                       TAB: "Tab", Escape: Langue.t("Échap"), Delete: Langue.t("Suppr"), BackSpace: Langue.t("Retour arrière"), Print: Langue.t("Impr. écran"),
                       left: "←", right: "→", up: "↑", down: "↓", period: ".", comma: ",", semicolon: ";", colon: ":", exclam: "!",
                       minus: "-", plus: "+", equal: "=", slash: "/", asterisk: "*", "code:49": "²" };
        return String(bind).split(" + ").map(p => noms[p] || p).join(" + ");
    }
    // À propos : nom de l'ordinateur, cartes graphiques, écrans, versions
    property var apropos: ({})
    Commande { id: pApropos; nom: "réglages : à propos"; commande: [reglages.outil, "apropos"]; onResultat: d => reglages.apropos = d }
    Commande { id: pWeb; nom: "réglages : applis web"; commande: [reglages.outilWeb, "liste"]; onResultat: d => reglages.webapps = d }
    Commande { id: pModelesWeb; nom: "réglages : modèles d'applis web"; commande: [reglages.outilWeb, "modeles"]; onResultat: d => reglages.modelesWeb = d }
    Commande { id: pImages; nom: "réglages : fonds d'écran"; commande: [reglages.outil, "images"]; onResultat: d => reglages.images = d }
    Commande { id: pEcrans; nom: "réglages : écrans"; commande: [reglages.outil, "ecrans"]; onResultat: d => reglages.ecrans = d }
    Commande { id: pEnergie; nom: "réglages : énergie"; commande: [reglages.outil, "energie-etat"]; onResultat: d => reglages.energieEtat = d }
    Commande { id: pDemarrage; nom: "réglages : démarrage"; commande: [reglages.outil, "demarrage"]; onResultat: d => reglages.demarrage = d }
    Commande { id: pInstantanes; nom: "réglages : instantanés"; commande: [reglages.outil, "instantanes"]; onResultat: d => reglages.instantanes = d }
    Commande { id: pImpression; nom: "réglages : imprimantes"; commande: [reglages.outil, "imprimantes"]; onResultat: d => reglages.impression = d }
    Commande { id: pStockage; nom: "réglages : stockage"; delai: 30000; commande: [reglages.outil, "stockage"]; onResultat: d => reglages.stockage = d }
    Commande { id: pAgendas; nom: "réglages : agendas"; commande: [reglages.outilAgenda]; onResultat: d => reglages.agendas = (d.agendas || []) }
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
        // erreur: "stderr" : le message d'erreur est celui de la commande elle-même
        stderr: StdioCollector { id: erreurAction }
        onStarted: {
            if (reglages.courante && reglages.courante.entree !== undefined)
                write(reglages.courante.entree + "\n");
        }
        onExited: code => {
            const t = reglages.courante;
            reglages.courante = null;
            if (t) {
                if (code !== 0 && t.erreur) reglages.message = t.erreur === "stderr" ? (erreurAction.text.trim().split("\n").pop() || Langue.t("Échec.")) : t.erreur;
                if (t.apres) t.apres(code);
            }
            reglages.suivante();
        }
    }
    function terminal(titre, commande) {
        Quickshell.execDetached([Foyer.lanceur, "--", "foot", "-T", titre].concat(commande));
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
        // Avant que l'état n'arrive : le thème affiché (nom écrit dans theme.json généré)
        case "theme": return String(etat.theme ? etat.theme.base : (Theme.donnees.nom || "")).replace(/^./, c => c.toUpperCase());
        case "accessibilite": return Theme.animations ? Langue.t("Texte, animations") : Langue.t("Animations réduites");
        case "confidentialite": return Langue.t("Fichiers récents, corbeille");
        case "applications": return Langue.t("Par défaut, démarrage, applis web");
        case "agendas": return Langue.t("Agendas branchés");
        case "systeme": return "Foyer " + (etat.foyer ? etat.foyer.version : "");
        case "maj": return pastille && pastille.majDispo > 0 ? pastille.majDispo + Langue.t(" mises à jour") : Langue.t("Instantanés, secours");
        case "stockage": return etat.disque ? octets(etat.disque.total - etat.disque.utilise) + Langue.t(" libres") : Langue.t("Espace disque");
        case "langue": return Langue.code === "en" ? "English" : "Français";
        case "fond": return Langue.t("Fond, ambiance, couleurs");
        case "hub": return Langue.t("Disposition, bureaux");
        case "telephone": return Langue.t("KDE Connect, Déjà Dup");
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
                touche: true
                onClic: reglages.retour()
            }
            Text {
                visible: reglages.page !== "accueil"
                text: Langue.t("Réglages ›")
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 13
            }
            // Atelier : le titre sur l'afficheur de l'appareil
            Rectangle {
                visible: Theme.retro
                implicitWidth: titreAffiche.implicitWidth + 28
                implicitHeight: 40
                radius: 8
                color: Theme.afficheur
                border.width: 2
                border.color: Theme.moduleBord
                Text {
                    id: titreAffiche
                    anchors.centerIn: parent
                    text: (reglages.titres[reglages.page] || "").toUpperCase()
                    color: Theme.encreAfficheur
                    font.family: Theme.policeAfficheur
                    font.pixelSize: 28
                }
            }
            Text {
                visible: !Theme.retro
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
            // Libellé de l'interrupteur : « Wi-Fi activé », « Bluetooth désactivé »
            Text {
                visible: reglages.page === "wifi" || reglages.page === "bluetooth"
                readonly property bool allume: reglages.page === "wifi" ? reglages.wifi.actif : reglages.bt.actif
                text: (reglages.page === "wifi" ? "Wi-Fi" : "Bluetooth") + " " + (allume ? Langue.t("activé") : Langue.t("désactivé"))
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 13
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
            color: Theme.alerte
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
                    confidentialite: vueConfidentialite, applications: vueDefauts, agendas: vueAgendas, systeme: vueSysteme, imprimantes: vueImprimantes,
                    fond: vueFond, hub: vueHub, telephone: vueTelephone, stockage: vueStockage, langue: vueLangue, maj: vueMaj
                })[reglages.page] || vueAccueil
                onLoaded: defile.contentY = 0
            }
        }
    }

    // ===================== Accueil =====================
    Component {
        id: vueAccueil
        RubriqueAccueil { reglages: soi }
    }

    // ===================== Compte =====================
    Component {
        id: vueCompte
        RubriqueCompte { reglages: soi }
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
            // Dossier des fonds (Images › Fonds) : ce qu'on y dépose passe en premier,
            // ici comme dans le carrousel (Super + Ctrl + Espace).
            RowLayout {
                visible: reglages.choixImage === "fond"
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.fillWidth: true
                    text: Langue.t("Tes images du dossier Images › Fonds passent en premier.")
                    wrapMode: Text.WordWrap
                    color: Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 12
                }
                Bouton {
                    texte: Langue.t("Ouvrir le dossier")
                    onClic: Quickshell.execDetached([reglages.outil, "dossier-fonds"])
                }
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
                    // Photo du compte : pas de GIF ni de vidéo
                    model: reglages.choixImage === "photo" ? reglages.images.filter(p => !Foyer.fondAnime(p)) : reglages.images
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
                            source: Foyer.vignetteFond(vignette.modelData)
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
        RubriqueWifi { reglages: soi }
    }

    // ===================== Bluetooth =====================
    Component {
        id: vueBt
        RubriqueBluetooth { reglages: soi }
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
        RubriqueSon { reglages: soi }
    }

    // ===================== Imprimantes et scanners =====================
    Component {
        id: vueImprimantes
        RubriqueImprimantes { reglages: soi }
    }

    // ===================== Écrans =====================
    Component {
        id: vueEcrans
        RubriqueEcrans { reglages: soi }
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
        RubriqueEnergie { reglages: soi }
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
        RubriqueEntrees { reglages: soi }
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
        RubriqueNotifications { reglages: soi }
    }

    // ===================== Thème =====================
    Component {
        id: vueTheme
        RubriqueTheme { reglages: soi }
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
        RubriqueAccessibilite { reglages: soi }
    }

    // ===================== Confidentialité =====================
    Component {
        id: vueConfidentialite
        RubriqueConfidentialite { reglages: soi }
    }

    // ===================== Applications par défaut =====================
    Component {
        id: vueDefauts
        RubriqueApplicationsDefaut { reglages: soi }
    }

    // ===================== Agendas =====================
    Component {
        id: vueAgendas
        RubriqueAgendas { reglages: soi }
    }

    // ===================== Fond d'écran et ambiance, Hub et bureaux =====================
    Component {
        id: vueFond
        RubriqueFond { reglages: soi }
    }
    Component {
        id: vueHub
        RubriqueHub { reglages: soi }
    }

    // ===================== Téléphone et sauvegarde =====================
    Component {
        id: vueTelephone
        RubriqueTelephone { reglages: soi }
    }

    // ===================== Stockage, langue, mises à jour, à propos =====================
    Component {
        id: vueStockage
        RubriqueStockage { reglages: soi }
    }
    Component {
        id: vueLangue
        RubriqueLangue { reglages: soi }
    }
    Component {
        id: vueMaj
        RubriqueMaj { reglages: soi }
    }
    Component {
        id: vueSysteme
        RubriqueSysteme { reglages: soi }
    }

}
