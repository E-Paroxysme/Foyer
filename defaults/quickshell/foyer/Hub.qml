// Géré par Foyer. Le hub : un seul point d'entrée (touche Super).
// v3, d'après les maquettes validées : panneau flottant, en-tête au choix,
// recherche qui pousse le contenu (calcul, applications, tuiles, fenêtres,
// fichiers, web), tuiles aux icônes officielles, lecteur avec égaliseur,
// fenêtres par bureau (3 dispositions), calendrier qui s'ouvre depuis la date.
// Couleurs, police, arrondis : Theme.qml. Disposition : ~/.config/foyer/disposition.json.
// v4 : l'accueil est fait de modules (Disposition.js) que le mode édition
// (clic droit › Modifier le hub, ou Super+Maj+E) déplace, redimensionne, range.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import "Caracteres.js" as Caracteres
import "Disposition.js" as Disposition
import "Icones.js" as Icones

PanelWindow {
    id: hub

    property bool ouvert: false
    property string vue: "accueil"          // accueil | calendrier | reglages
    property var pastille: null             // donnée par shell.qml (Ne pas déranger dans les réglages)
    property var tuiles: []
    property var disposition: ({})
    property var resultats: []
    property var fichiers: []
    property var contenus: []
    property int selection: 0
    property int curseur: -1                // sans recherche : tuiles puis fenêtres
    property int segment: 0                 // disposition « segments » : 0 = tous
    property bool cavaDispo: false
    property var barres: []
    property date maintenant: new Date()

    readonly property string home: Quickshell.env("HOME")
    readonly property bool enRecherche: recherche.text.length > 0
    readonly property int nbTuiles: modulePlace("touches") ? tuiles.length : 0
    readonly property int colonnes: modTouches.colonnesTouches
    readonly property var fenetres: listerFenetres()
    readonly property var fenetresVisibles: segment === 0 ? fenetres : fenetres.filter(f => f.bureau === segment)
    readonly property var lecteur: lecteurActif()
    readonly property string entete: disposition.entete || "compacte"
    readonly property string modeBureaux: disposition.bureaux || "titres"
    readonly property bool afficherMusique: modulePlace("cassette")
    readonly property bool afficherFenetres: modulePlace("fenetres")
    readonly property bool egaliseur: (disposition.visualiseur || "colonnes") === "colonnes"
    readonly property int nbBarres: Theme.eco ? 12 : 24
    // Thème Atelier : instruments (vumètres) et touches de l'atelier
    readonly property bool afficherInstruments: modulePlace("instruments")
    property var sondes: ({ cpu: 0, gpu: 0, mem: 0, temp: null, tempGpu: null, memUtilisee: 0, memTotale: 1 })
    property var meteo: null
    property alias defilement: defileur.contentY
    property alias texteRecherche: recherche.text
    // Vues créées à leur première ouverture (VueDifferee) : null avant.
    readonly property var vueCalendrier: chargeCalendrier.item
    readonly property var vueMixeur: chargeMixeur.item
    readonly property var vueRadio: chargeRadio.item
    readonly property var vueCalcul: chargeCalcul.item
    readonly property var vueLogitheque: chargeLogitheque.item
    readonly property var vueApplications: chargeApplications.item
    readonly property var vueReglages: chargeReglages.item
    readonly property var vuePressePapier: chargePressePapier.item
    readonly property var soiMeme: hub

    // --- Modules de l'accueil -------------------------------------------------
    // disp : la disposition lue (ou en cours de modification), toujours complète.
    property var dispLocale: null
    readonly property var disp: dispLocale || Disposition.normaliser(disposition, Theme.retro)
    readonly property string position: disp.position
    readonly property bool lateral: position === "gauche" || position === "droite"
    readonly property bool deuxColonnes: (position === "large" || position === "store") && vue === "accueil"
    // Plus d'air en mode édition, pour les étiquettes des cadres
    readonly property int ecartModules: edition ? 30 : 18
    property var modules: ({})               // cle → ModuleHub (inscrits au démarrage)
    property var geo: ({ places: {}, rangees: [], hauteur: 0 })
    property bool placementPrevu: false
    property bool animerPlacement: false
    // Mode édition
    property bool edition: false
    property string glisse: ""              // module tenu
    property var cibleGlisse: null          // zone sous le pointeur (Disposition.cible)
    property point pointeur: Qt.point(0, 0)  // dans zoneModules
    property string redim: ""               // module dont on change la taille
    property int tuileGlissee: -1
    property string genreGlisse: "tuile"     // « tuile » ou « atelier »
    property int tuileCible: -1
    readonly property string epingler: home + "/.local/share/foyer/bin/foyer-epingler"
    readonly property var touchesBas: disp.atelier.map(id => touchesAtelier.find(t => t.id === id)).filter(t => t)
    readonly property var touchesAjoutables: touchesAtelier.filter(t => disp.atelier.indexOf(t.id) < 0)
    // Deux fenêtres qui se chevauchent : bureau en fenêtres flottantes
    function ouvrirBulle(sorte, source, etat, module) {
        bulleRapide.montrer(sorte, source, etat);
        bulleRapide.change.disconnect(module.lire);
        bulleRapide.change.connect(module.lire);
    }
    // Interrupteur marche/arrêt (bouton du coin de l'en-tête)
    readonly property string traceArret: "M12 3v8M7.2 6.3a7.5 7.5 0 1 0 9.6 0"
    readonly property string traceFlottant: "M3 9h11v10H3zM10 5h11v10h-4"
    readonly property var touchesAtelier: [
        { id: "mixeur", texte: Langue.t("MIXEUR"), nom: Langue.t("Mixeur"), trace: "M5 4v16M12 4v16M19 4v16M3 15h4M10 8h4M17 13h4" },
        { id: "radio", texte: Langue.t("RADIO"), nom: Langue.t("Radio"), led: true, trace: "M4 9h16v11H4zM7 9l9-5M8 14.5a1.5 1.5 0 1 0 0.01 0M13 13h4M13 16h4" },
        { id: "calculatrice", texte: Langue.t("CALCUL"), nom: Langue.t("Calcul"), trace: "M6 3h12v18H6zM9 7h6M9 12h.01M12 12h.01M15 12h.01M9 16h.01M12 16h.01M15 16h.01" },
        { id: "meteo", texte: meteo ? Langue.t("MÉTÉO ") + Math.round(meteo.actuel.temperature) + "°" : Langue.t("MÉTÉO"), nom: meteo ? Math.round(meteo.actuel.temperature) + "°" : Langue.t("Météo"), trace: "M7 18h10a4 4 0 0 0 0-8 6 6 0 0 0-11.5 2A3 3 0 0 0 7 18z" },
        { id: "envoi", texte: Langue.t("ENVOI"), nom: Langue.t("Envoi"), trace: "M4 12l16-8-6 16-3-7zM11 13l9-9" },
        { id: "fenetres", texte: Langue.t("FENÊTRES"), nom: Langue.t("Fenêtres"), trace: "M3 4h8v7H3zM13 4h8v7h-8zM3 13h8v7H3zM13 13h8v7h-8z" },
        { id: "logitheque", texte: Langue.t("APPLIS"), nom: Langue.t("Applis"), trace: "M4 7h16l-1.5 12h-13zM9 7V5a3 3 0 0 1 6 0v2" },
        { id: "applications", texte: Langue.t("TOUTES"), nom: Langue.t("Toutes les applis"), trace: "M4 4h4v4H4zM10 4h4v4h-4zM16 4h4v4h-4zM4 10h4v4H4zM10 10h4v4h-4zM16 10h4v4h-4zM4 16h4v4H4zM10 16h4v4h-4zM16 16h4v4h-4z" },
        { id: "capture", texte: Langue.t("CAPTURE"), nom: Langue.t("Capture"), trace: "M4 8V5h3M17 5h3v3M20 16v3h-3M7 19H4v-3M9 12a3 3 0 1 0 6 0a3 3 0 1 0-6 0" },
        { id: "calendrier", texte: Langue.t("AGENDA"), nom: Langue.t("Agenda"), trace: "M4 6h16v14H4zM4 10h16M8 3v5M16 3v5" },
        { id: "reglages", texte: Langue.t("RÉGLAGES"), nom: Langue.t("Réglages"), trace: "M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6zM12 3v3M12 18v3M3 12h3M18 12h3M5.6 5.6l2.1 2.1M16.3 16.3l2.1 2.1M5.6 18.4l2.1-2.1M16.3 7.7l2.1-2.1" },
        { id: "verrou", texte: Langue.t("VERROU"), nom: Langue.t("Verrouiller"), trace: "M6 11h12v9H6zM8 11V8a4 4 0 0 1 8 0v3" },
        { id: "pressepapier", texte: Langue.t("COPIÉS"), nom: Langue.t("Presse-papier"), trace: "M9 4h6v3H9zM7 5.5H5V21h14V5.5h-2M8.5 11h7M8.5 14.5h7M8.5 18h4" },
        { id: "clavier", texte: Langue.t("CLAVIER"), nom: Langue.t("Clavier à l'écran"), trace: "M3 7h18v11H3zM6 10h1M9 10h1M12 10h1M15 10h1M18 10h0.5M6 13h1M9 13h6M17 13h1M8 16h8" }
    ]
    function retirerTouche(i) {
        appliquer(Disposition.retirerTouche(disp, i), true);
    }
    function ajouterTouche(id) {
        appliquer(Disposition.ajouterTouche(disp, id), true);
    }

    function modulePlace(cle) {
        return disp.rangees.some(r => r.indexOf(cle) >= 0);
    }
    function tailleDe(cle) {
        return Disposition.taille(disp.tailles, cle);
    }
    function voisinsDe(cle) {
        const r = disp.rangees.find(x => x.indexOf(cle) >= 0);
        return r ? r.length : 0;
    }
    function inscrire(cle, item) {
        modules[cle] = item;
        replacer();
    }
    function replacer() {
        if (placementPrevu)
            return;
        placementPrevu = true;
        Qt.callLater(placerModules);
    }
    // Place chaque module (x, y, largeur) d'après la disposition et les hauteurs.
    function placerModules() {
        placementPrevu = false;
        const largeur = zoneModules.width;
        if (largeur <= 0)
            return;
        const hauteurs = {};
        for (const cle in modules) {
            const m = modules[cle];
            m.place = modulePlace(cle);
            hauteurs[cle] = m.place ? m.height : 0;
        }
        const g = Disposition.placer(disp, largeur, hauteurs, ecartModules, deuxColonnes ? 2 : 1);
        for (const cle in modules) {
            const p = g.places[cle];
            if (p) {
                modules[cle].x = p.x;
                modules[cle].y = p.y;
                modules[cle].width = p.w;
                modules[cle].hauteurCase = p.hCase || p.h;
            }
        }
        geo = g;
    }
    onDispChanged: replacer()
    // Recherche : les modules glissent vers leur nouvelle place au lieu de sauter.
    function glisserModules() {
        if (!Theme.animations || Theme.eco)
            return;
        animerPlacement = true;
        finAnimation.restart();
    }
    onEnRechercheChanged: glisserModules()
    onResultatsChanged: if (enRecherche) glisserModules()
    onDeuxColonnesChanged: replacer()
    onEcartModulesChanged: replacer()
    onEditionChanged: {
        animerPlacement = false;
        replacer();
        if (!edition) {
            glisse = "";
            cibleGlisse = null;
            tuileGlissee = -1;
            choisiClavier = "";
            tenuClavier = false;
            // dispLocale reste jusqu'à la relecture du fichier (onDispositionChanged) :
            // pas de retour visuel à l'ancienne disposition entre-temps.
        }
    }
    onDispositionChanged: {
        if (!edition)
            dispLocale = null;
    }

    // Change la disposition (et l'enregistre dans disposition.json)
    function appliquer(n, enregistrer) {
        if (!n)
            return;
        animerPlacement = true;
        dispLocale = n;
        finAnimation.restart();
        if (enregistrer)
            enregistrerDisposition();
    }
    Timer {
        id: finAnimation
        interval: 400
        onTriggered: hub.animerPlacement = false
    }
    // Plusieurs changements rapprochés (clics sur +, crans) : une seule écriture,
    // 400 ms après le dernier, pour que les écritures ne se doublent pas.
    function enregistrerDisposition() {
        delaiEnregistrement.restart();
    }
    Timer {
        id: delaiEnregistrement
        interval: 400
        onTriggered: hub.ecrireDisposition()
    }
    function ecrireDisposition() {
        const m = Disposition.pourFichier(disp);
        // Les anciennes cases de Réglages › Thème suivent
        m.widgets = { musique: modulePlace("cassette"), fenetres: modulePlace("fenetres"), instruments: modulePlace("instruments") };
        executer([home + "/.local/share/foyer/bin/foyer-reglages", "disposition", "modules=" + JSON.stringify(m)]);
    }
    function modifier() {
        ouvert = true;
        vue = "accueil";
        recherche.text = "";
        edition = true;
    }
    function actionEdition(quoi) {
        if (quoi === "terminer") {
            edition = false;
            recherche.forceActiveFocus();
        } else if (quoi === "defaut") {
            const d = Disposition.parDefaut(Theme.retro);
            d.position = position;
            appliquer(Disposition.normaliser(d, Theme.retro), true);
        } else if (quoi === "module") {
            defileur.contentY = Math.max(0, defileur.contentHeight - defileur.height);
        }
    }
    function choisirPosition(p) {
        const n = JSON.parse(JSON.stringify(disp));
        n.position = p;
        appliquer(n, true);
    }
    function retirerModule(cle) {
        appliquer(Disposition.retirer(disp, cle), true);
    }
    function ajouterModule(cle) {
        appliquer(Disposition.ajouter(disp, cle), true);
        Qt.callLater(() => defileur.contentY = Math.max(0, defileur.contentHeight - defileur.height));
    }
    function changerTaille(cle, h, l, enregistrer) {
        appliquer(Disposition.redimensionner(disp, cle, h, l), enregistrer);
    }

    // --- Glisser-déposer des modules (et des puces du tiroir) -----------------
    function debutGlisse(cle, item, mx, my) {
        glisse = cle;
        cibleGlisse = null;
        pointeur = item.mapToItem(zoneModules, mx, my);
    }
    function bougeGlisse(item, mx, my) {
        if (!glisse)
            return;
        const p = item.mapToItem(zoneModules, mx, my);
        pointeur = p;
        // Au-dessus du tiroir : le module y retourne
        const t = item.mapToItem(tiroirEdition, mx, my);
        if (t.x >= 0 && t.y >= 0 && t.x <= tiroirEdition.width && t.y <= tiroirEdition.height)
            cibleGlisse = { zone: "tiroir", ok: modulePlace(glisse) && !Disposition.CATALOGUE[glisse].fixe };
        else if (p.y < -30)
            cibleGlisse = null;
        else
            cibleGlisse = Disposition.cible(disp, geo, glisse, p.x, p.y, ecartModules);
        // Défilement automatique près des bords
        const d = item.mapToItem(defileur, mx, my);
        if (d.y < 50)
            defileur.contentY = Math.max(0, defileur.contentY - 14);
        else if (d.y > defileur.height - 50)
            defileur.contentY = Math.max(0, Math.min(defileur.contentHeight - defileur.height, defileur.contentY + 14));
    }
    function finGlisse() {
        const c = cibleGlisse, id = glisse;
        glisse = "";
        cibleGlisse = null;
        if (!c || !c.ok || !id)
            return;
        if (c.zone === "tiroir")
            appliquer(Disposition.retirer(disp, id), true);
        else
            appliquer(Disposition.deposer(disp, id, c.zone), true);
    }
    // Banc d'essai : « cle,x1,y1,x2,y2 » tient un module et le promène (sans lâcher)
    function essaiGlisse(t) {
        const a = String(t).split(",");
        debutGlisse(a[0], zoneModules, Number(a[1]), Number(a[2]));
        bougeGlisse(zoneModules, Number(a[3]), Number(a[4]));
    }
    function annulerGlisse() {
        glisse = "";
        cibleGlisse = null;
    }

    // --- Épingler au hub (touches) ----------------------------------------------
    function tuileSous(grille, x, y) {
        for (let i = 0; i < grille.children.length; i++) {
            const c = grille.children[i];
            if (c.index !== undefined && c.visible && x >= c.x && x < c.x + c.width && y >= c.y && y < c.y + c.height)
                return c.index;
        }
        return -1;
    }
    function deposerTuile() {
        const de = tuileGlissee, vers = tuileCible;
        tuileGlissee = -1;
        tuileCible = -1;
        if (de < 0 || vers < 0 || de === vers)
            return;
        if (genreGlisse === "atelier") {
            appliquer(Disposition.deplacerTouche(disp, de, vers), true);
            return;
        }
        const t = tuiles.slice();
        t.splice(vers, 0, t.splice(de, 1)[0]);
        tuiles = t;                               // tout de suite à l'écran ; le fichier suit
        // Par identifiants : juste même si le fichier n'a pas encore été relu
        if (t.every(x => x.id))
            executer([epingler, "ordre", t.map(x => x.id).join(",")]);
    }
    function desepingler(i) {
        const t = tuiles.slice();
        const parti = t.splice(i, 1)[0];
        tuiles = t;
        executer([epingler, "retirer", parti && parti.id ? parti.id : String(i)]);
    }
    function epinglerResultat(r) {
        if (!r)
            return;
        if (r.genre === "app" && r.donnee)
            executer([epingler, "app", r.donnee.id]);
        else if (r.genre === "fichier")
            executer([epingler, "chemin", r.valeur]);
        else if (r.genre === "web")
            executer([epingler, "site", r.valeur, recherche.text.trim()]);
    }
    function epinglerTexte(t) {
        t = (t || "").trim();
        if (!t)
            return;
        executer([epingler, "auto", t]);
        tiroirEdition.viderChamp();
    }
    function actionBas(id) {
        switch (id) {
        case "envoi":
            ouvert = false;
            Quickshell.execDetached(["uwsm", "app", "--", "flatpak", "run", "org.localsend.localsend_app"]);
            break;
        case "fenetres":
            Quickshell.execDetached(["qs", "-c", "foyer", "ipc", "call", "systeme", "fenetres"]);
            break;
        case "applications":
            ouvrirApplications();
            break;
        case "capture":
            ouvert = false;
            Quickshell.execDetached(["sh", "-c", "sleep 0.4; exec " + home + "/.local/share/foyer/bin/foyer-capture"]);
            break;
        case "calendrier":
            ouvrirCalendrier();
            break;
        case "reglages":
            ouvrirReglages("accueil");
            break;
        case "clavier":
            // Clavier à l'écran (wvkbd, installé si l'écran est tactile) : afficher / cacher
            Quickshell.execDetached(["sh", "-c", "pkill -RTMIN -x wvkbd-deskintl || notify-send -a Foyer \"Clavier à l'écran\" \"Pas installé : il s'installe tout seul quand l'écran est tactile.\""]);
            break;
        case "verrou":
            ouvert = false;
            Quickshell.execDetached(["loginctl", "lock-session"]);
            break;
        case "arret":
            // Menu verrouiller / déconnecter / veille / redémarrer / éteindre (Securite.qml),
            // avec confirmation pour ce qui ferme la session.
            ouvert = false;
            Quickshell.execDetached(["qs", "-c", "foyer", "ipc", "call", "systeme", "securite"]);
            break;
        default:
            ouvrirVue(id);
        }
    }

    visible: ouvert
    color: "transparent"
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    WlrLayershell.namespace: "foyer-hub"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onOuvertChanged: {
        if (!ouvert) {
            edition = false;
            ouvertureDouce.complete();  // pas de panneau à moitié transparent à la prochaine ouverture
        }
        if (ouvert) {
            Sons.jouer("ouverture");
            if (Theme.animations && !Theme.eco && (hub.lateral || hub.position === "store"))
                entree.restart();
            else if (Theme.retro && Theme.animations && !Theme.eco)
                allumage.restart();
            else if (Theme.animations && !Theme.eco)
                ouvertureDouce.restart();
            maintenant = new Date();
            vue = "accueil";
            recherche.text = "";
            selection = 0;
            curseur = -1;
            segment = 0;
            recherche.forceActiveFocus();
            try {
                Hyprland.refreshToplevels();
            } catch (e) {}
        }
    }

    onFenetresChanged: {
        const total = nbTuiles + (fenetresVisibles ? fenetresVisibles.length : 0);
        if (curseur >= total)
            curseur = total - 1;
    }

    // --- Données ------------------------------------------------------------
    FileView {
        path: hub.home + "/.config/foyer/tuiles.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text());
                hub.tuiles = Array.isArray(d) ? d : (d.tuiles || []);
            } catch (e) {
                console.warn("tuiles.json illisible : " + e);
                hub.tuiles = [];
            }
        }
    }

    FileView {
        id: fichierDisposition
        property int essais: 0
        path: hub.home + "/.config/foyer/disposition.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                hub.disposition = JSON.parse(text());
                essais = 0;
            } catch (e) {
                // Lu au mauvais moment (fichier en cours de remplacement, lecture
                // vide) : on garde la disposition actuelle et on relit un peu plus
                // tard. Ce n'est qu'après plusieurs échecs que le fichier est
                // vraiment abîmé : disposition par défaut.
                if (essais < 3) {
                    essais++;
                    relireDisposition.restart();
                } else {
                    console.warn("disposition.json illisible : " + e);
                    if (!hub.disposition || Object.keys(hub.disposition).length === 0)
                        hub.disposition = {};
                    essais = 0;
                }
            }
        }
    }
    Timer {
        id: relireDisposition
        interval: 300
        onTriggered: fichierDisposition.reload()
    }

    Timer {
        interval: 1000
        running: hub.ouvert
        repeat: true
        onTriggered: hub.maintenant = new Date()
    }

    // Vumètres : mesures chaque seconde, seulement quand le hub est ouvert.
    Process {
        running: hub.ouvert && hub.afficherInstruments
        command: [hub.home + "/.local/share/foyer/bin/foyer-sondes"]
        stdout: SplitParser {
            onRead: data => {
                try {
                    hub.sondes = JSON.parse(data);
                } catch (e) {}
            }
        }
    }
    // Météo : relue à chaque ouverture si elle date de plus de 30 minutes.
    Process {
        id: lectureMeteo
        property double derniere: 0
        command: [hub.home + "/.local/share/foyer/bin/foyer-reglages", "meteo"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const m = JSON.parse(text);
                    if (m && m.actuel)
                        hub.meteo = m;
                } catch (e) {}
            }
        }
    }
    onVisibleChanged: {
        if (visible && (Theme.retro || modulePlace("meteo")) && Date.now() - lectureMeteo.derniere > 30 * 60000) {
            lectureMeteo.derniere = Date.now();
            lectureMeteo.running = true;
        }
    }

    // Égaliseur : cava, seulement quand le hub est ouvert et qu'une musique joue.
    Process {
        running: true
        command: ["sh", "-c", "command -v cava"]
        onExited: code => hub.cavaDispo = code === 0
    }
    Process {
        running: hub.ouvert && hub.cavaDispo && hub.egaliseur && hub.afficherMusique && hub.lecteur !== null && hub.lecteur.isPlaying
        command: ["cava", "-p", hub.home + "/.local/state/foyer/genere/cava.conf"]
        stdout: SplitParser {
            onRead: data => hub.barres = data.split(";").filter(x => x !== "").map(x => Math.min(1, parseInt(x) / 100))
        }
        onRunningChanged: if (!running) hub.barres = []
    }

    // Recherche de fichiers (fd), lancée un court instant après la frappe.
    Process {
        id: chercheFichiers
        property var lignes: []
        stdout: SplitParser {
            onRead: data => chercheFichiers.lignes.push(data)
        }
        onExited: {
            hub.fichiers = chercheFichiers.lignes.slice();
            hub.resultats = hub.chercher(recherche.text);
        }
    }
    Timer {
        id: delaiFichiers
        interval: 220
        onTriggered: {
            const q = recherche.text.trim();
            chercheFichiers.running = false;
            chercheFichiers.lignes = [];
            if (q.length < 3) {
                hub.fichiers = [];
                hub.contenus = [];
                return;
            }
            chercheFichiers.command = ["fd", "-i", "-F", "-t", "f", "--max-results", "4", "--max-depth", "6", q, hub.home];
            chercheFichiers.running = true;
            delaiContenu.restart();
        }
    }
    // Recherche dans le texte des documents (PDF, Word, LibreOffice…) avec rga :
    // plus lente, lancée seulement quand la frappe s'arrête.
    Process {
        id: chercheContenu
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    hub.contenus = JSON.parse(text);
                } catch (e) {
                    hub.contenus = [];
                }
                hub.resultats = hub.chercher(recherche.text);
            }
        }
    }
    Timer {
        id: delaiContenu
        interval: 650
        onTriggered: {
            const q = recherche.text.trim();
            chercheContenu.running = false;
            hub.contenus = [];
            if (q.length < 3 || /^[=:>!?]/.test(q))
                return;
            chercheContenu.command = [hub.home + "/.local/share/foyer/bin/foyer-reglages", "contenu"].concat(q.split(/\s+/));
            chercheContenu.running = true;
        }
    }

    // --- Fonctions ----------------------------------------------------------
    function normaliser(s) {
        let t = (s || "").toString().toLowerCase();
        try {
            t = t.normalize("NFD").replace(/[̀-ͯ]/g, "");
        } catch (e) {}
        return t;
    }

    function calculer(q) {
        const expr = q.replace(/,/g, ".").replace(/×/g, "*").replace(/÷/g, "/").replace(/\^/g, "**");
        if (!/^[\d\s+\-*/().%]+$/.test(expr) || !/\d/.test(expr) || !/[+\-*/%]/.test(expr))
            return null;
        try {
            const r = Function('"use strict"; return (' + expr + ');')();
            if (typeof r !== "number" || !isFinite(r))
                return null;
            return Math.round(r * 1e10) / 1e10;
        } catch (e) {
            return null;
        }
    }

    function chercher(texte) {
        const brut = texte.trim();
        const q = normaliser(brut);
        if (q.length === 0)
            return [];
        const res = [];
        // « : » en tête : emojis et caractères spéciaux seulement.
        if (brut.startsWith(":")) {
            for (const c of Caracteres.chercher(normaliser(brut.slice(1)).trim(), normaliser, true, 24))
                res.push({ genre: "caractere", groupe: Langue.t("Emojis et caractères · Entrée pour insérer"), nom: c.nom, detail: "", icone: c.car, valeur: c.car });
            return res;
        }
        const calcul = calculer(brut);
        if (calcul !== null)
            res.push({ genre: "calcul", groupe: Langue.t("Calcul"), nom: brut.replace(/\*/g, " × ") + " = " + String(calcul).replace(".", ","), detail: Langue.t("Entrée pour copier"), icone: "", valeur: String(calcul) });

        // Réglages : « wifi », « son », « thème »… ouvrent directement la bonne rubrique.
        const motsReglages = [
            ["accueil", Langue.t("Réglages"), Langue.t("reglages parametres preferences configuration options")],
            ["wifi", "Wi-Fi", Langue.t("wifi wi-fi reseau internet connexion sans fil")],
            ["bluetooth", "Bluetooth", Langue.t("bluetooth casque ecouteurs souris sans fil appairer")],
            ["son", Langue.t("Son"), Langue.t("sons systeme clic son volume audio haut-parleurs micro micros sortie casque")],
            ["ecrans", Langue.t("Écrans"), Langue.t("ecran ecrans luminosite affichage echelle videoprojecteur projecteur recopie resolution nocturne nuit lumiere bleue orientation taille zoom grossir agrandir")],
            ["energie", Langue.t("Énergie"), Langue.t("energie batterie veille verrouillage capot charge economie")],
            ["wifi", Langue.t("Mode avion"), Langue.t("avion mode avion")],
            ["entrees", Langue.t("Souris et clavier"), Langue.t("souris clavier pave tactile touchpad pointeur defilement disposition azerty qwerty bepo")],
            ["notifications", Langue.t("Notifications"), Langue.t("notifications ne pas deranger alertes")],
            ["theme", Langue.t("Thème"), Langue.t("theme couleur couleurs accent transparence arrondi apparence")],
            ["accessibilite", Langue.t("Accessibilité"), Langue.t("accessibilite taille texte police grand animations contraste")],
            ["confidentialite", Langue.t("Confidentialité"), Langue.t("confidentialite vie privee fichiers recents corbeille presse-papier")],
            ["applications", Langue.t("Applications"), Langue.t("applications par defaut navigateur courriel pdf ouvrir avec demarrage automatique")],
            ["agendas", Langue.t("Agendas"), Langue.t("agenda agendas calendrier caldav ical")],
            ["imprimantes", Langue.t("Imprimantes"), Langue.t("imprimante imprimer scanner numeriser scan cups")],
            ["systeme", Langue.t("Système"), Langue.t("systeme mise a jour version disque stockage a propos imprimante heure date instantane instantanes btrfs sauvegarde snapper restaurer")],
            ["compte", Langue.t("Compte"), Langue.t("compte photo nom mot de passe utilisateur fond d'ecran avatar langue anglais english")],
            ["personnaliser", Langue.t("Personnaliser le hub"), Langue.t("personnaliser disposition hub en-tete egaliseur blocs")],
            ["applications-toutes", Langue.t("Toutes les applications"), Langue.t("toutes applications programmes logiciels liste")],
            ["logitheque", Langue.t("Logithèque"), Langue.t("logitheque installer installation logiciel application telecharger store magasin flathub aur jeux steam appimage")]
        ];
        let nbReglages = 0;
        for (const m of motsReglages) {
            if (nbReglages < 2 && (normaliser(m[1]).startsWith(q) || m[2].split(" ").some(w => q.length >= 3 && w.startsWith(q))))
                res.push({ genre: "reglage", groupe: Langue.t("Réglages"), nom: m[1], detail: m[0] === "accueil" ? Langue.t("Tous les réglages") : (m[0] === "personnaliser" ? Langue.t("Disposition du hub") : Langue.t("Réglages › ") + m[1]), icone: "", trace: Icones.reglages[({ personnaliser: "theme", "applications-toutes": "applications", logitheque: "applications" })[m[0]] || m[0]] || Icones.reglages.systeme, valeur: m[0] }), nbReglages++;
        }

        // Actions rapides : rester éveillé, enregistrer l'écran, projecteur, mise à jour…
        const p = hub.pastille;
        const actions = [
            ["eveille", p && p.eveille ? Langue.t("Ne plus rester éveillé") : Langue.t("Rester éveillé"), "☕", Langue.t("rester eveille veille caffeine empecher ecran allume reveil"), p && p.eveille ? Langue.t("Actif : la veille est bloquée") : Langue.t("Bloque la mise en veille")],
            ["capture", Langue.t("Capture d'écran"), "▣", Langue.t("capture ecran impression impr screenshot copie image"), Langue.t("Impr. écran")],
            ["enregistrer", p && p.enregistre ? Langue.t("Arrêter l'enregistrement") : Langue.t("Enregistrer l'écran"), "⏺", Langue.t("enregistrer enregistrement video ecran filmer capture tutoriel"), Langue.t("Super + Alt + R")],
            ["enregistrer-zone", Langue.t("Enregistrer une zone de l'écran"), "⬚", Langue.t("enregistrer enregistrement video zone partie filmer"), Langue.t("Super + Alt + Maj + R")],
            ["projection", Langue.t("Affichage du projecteur"), "⧉", Langue.t("projecteur videoprojecteur dupliquer etendre recopie affichage presentation second ecran"), Langue.t("Super + P")],
            ["maj", p && p.majDispo > 0 ? Langue.t("Mettre à jour (") + p.majDispo + ")" : Langue.t("Mettre à jour"), "⟳", Langue.t("mise a jour mettre a jour maj update upgrade"), Langue.t("Lance « foyer update » dans un terminal")],
            ["modifier-hub", Langue.t("Modifier le hub"), "✥", Langue.t("modifier hub disposition modules deplacer glisser edition personnaliser position panneau gauche droite"), Langue.t("Super + Maj + E")],
            ["bureau-mode", Langue.t("Bureau flottant ou en tuiles"), "▣", Langue.t("bureau flottant fenetres flottantes tuiles mosaique disposition chevauchement"), "Super + T"],
            ["deroulant", Langue.t("Terminal déroulant"), "▾", Langue.t("terminal deroulant console quake commande shell"), Langue.t("Super + ²")],
            ["pressepapier", Langue.t("Presse-papier"), "📋", Langue.t("presse papier copier coller copie historique clipboard epingler"), Langue.t("Super + V")],
            ["arret", Langue.t("Éteindre, redémarrer, veille…"), "⏻", Langue.t("eteindre arret redemarrer reboot veille deconnecter deconnexion quitter session verrouiller"), Langue.t("Ctrl + Alt + Suppr")],
            ["caracteres", Langue.t("Emojis et caractères spéciaux"), "☺", Langue.t("emoji emojis smiley caractere caracteres speciaux symbole accent majuscule"), "Super + ; ou « : » dans la recherche"]
        ];
        for (const a of actions) {
            if (normaliser(a[1]).startsWith(q) || a[3].split(" ").some(w => q.length >= 3 && w.startsWith(q)))
                res.push({ genre: "action", groupe: Langue.t("Actions"), nom: a[1], detail: a[4], icone: a[2], valeur: a[0] });
        }
        // Caractères spéciaux sur un mot exact ou presque (« oe », « euro », « guillemets »)
        if (q.length >= 2 && res.length < 6) {
            for (const c of Caracteres.chercher(q, normaliser, false, 3))
                res.push({ genre: "caractere", groupe: Langue.t("Caractères"), nom: c.nom, detail: Langue.t("Entrée pour insérer"), icone: c.car, valeur: c.car });
        }

        const apps = [];
        for (const a of DesktopEntries.applications.values) {
            const n = normaliser(a.name);
            const g = normaliser(a.genericName);
            const k = (a.keywords || []).map(normaliser).join(" ");
            let score = -1;
            if (n.startsWith(q)) score = 0;
            else if (n.includes(q)) score = 1;
            else if (g.includes(q) || k.includes(q)) score = 2;
            if (score >= 0)
                apps.push({ genre: "app", groupe: Langue.t("Applications"), nom: a.name, detail: a.genericName || a.comment || "", icone: a.icon || "", donnee: a, score: score });
        }
        apps.sort((x, y) => x.score - y.score || x.nom.localeCompare(y.nom));
        res.push(...apps.slice(0, 4));

        const tuilesTrouvees = hub.tuiles.filter(t => normaliser(t.nom).includes(q) || normaliser(t.description).includes(q)).slice(0, 3);
        for (const t of tuilesTrouvees)
            res.push({ genre: "tuile", groupe: Langue.t("Tuiles"), nom: t.nom, detail: t.description || "", icone: iconeTuile(t), donnee: t });

        const fen = hub.fenetres.filter(f => normaliser(f.fenetre.title).includes(q) || normaliser(f.fenetre.appId).includes(q)).slice(0, 3);
        for (const f of fen) {
            const e = DesktopEntries.heuristicLookup(f.fenetre.appId);
            res.push({ genre: "fenetre", groupe: Langue.t("Fenêtres ouvertes"), nom: f.fenetre.title || f.fenetre.appId, detail: f.bureau > 0 ? Langue.t("Bureau ") + f.bureau : "", icone: e ? e.icon : f.fenetre.appId, donnee: f.fenetre });
        }

        for (const chemin of hub.fichiers) {
            const morceaux = chemin.split("/");
            res.push({ genre: "fichier", groupe: Langue.t("Fichiers"), nom: morceaux[morceaux.length - 1], detail: chemin.replace(hub.home, "~").split("/").slice(0, -1).join("/"), icone: "text-x-generic", valeur: chemin });
        }

        for (const c of hub.contenus) {
            if (hub.fichiers.includes(c.chemin))
                continue;
            res.push({ genre: "fichier", groupe: Langue.t("Dans les documents"), nom: c.nom, extrait: c.extrait, detail: c.chemin.replace(hub.home, "~").split("/").slice(0, -1).join("/"), icone: "text-x-generic", valeur: c.chemin });
        }

        res.push({ genre: "web", groupe: "Web", nom: Langue.t("Rechercher « ") + brut + Langue.t(" » sur le web"), detail: "DuckDuckGo", icone: "", valeur: "https://duckduckgo.com/?q=" + encodeURIComponent(brut) });
        return res;
    }

    function listerFenetres() {
        const hypr = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        const liste = ToplevelManager.toplevels.values.map((t, i) => {
            let bureau = 0, reduite = false, adresse = "";
            for (const h of hypr) {
                if (h.wayland === t) {
                    bureau = h.workspace ? h.workspace.id : 0;
                    // Bouton « réduire » des barres de titre : la fenêtre part sur ce bureau caché.
                    reduite = !!h.workspace && h.workspace.name === "special:reduites";
                    adresse = h.address ? (String(h.address).startsWith("0x") ? String(h.address) : "0x" + h.address) : "";
                    break;
                }
            }
            return { fenetre: t, bureau: bureau, ordre: i, reduite: reduite, adresse: adresse };
        });
        const rang = b => (b > 0 ? b : 1000 - b);
        liste.sort((a, b) => rang(a.bureau) - rang(b.bureau) || a.ordre - b.ordre);
        return liste;
    }

    function bureauxOuverts() {
        const ids = [];
        for (const f of hub.fenetres)
            if (f.bureau > 0 && !ids.includes(f.bureau))
                ids.push(f.bureau);
        return ids;
    }

    function nomBureau(b) {
        if (b > 0) {
            const actuel = Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === b;
            return Langue.t("Bureau ") + b + (actuel ? Langue.t(" · actuel") : "");
        }
        return b < 0 ? (hub.fenetres.some(f => f.bureau === b && f.reduite) ? Langue.t("Fenêtres réduites") : Langue.t("Bureau spécial")) : Langue.t("Fenêtres ouvertes");
    }

    // Affiche une fenêtre ; si elle est réduite, la ramène d'abord sur le bureau actuel.
    function montrerFenetre(t) {
        const e = hub.fenetres.find(f => f.fenetre === t);
        if (e && e.reduite && e.adresse && Hyprland.focusedWorkspace) {
            const fen = "address:" + e.adresse;
            executer(["sh", "-c", "hyprctl dispatch \"hl.dsp.window.move({ workspace = " + Hyprland.focusedWorkspace.id + ", window = '" + fen + "', follow = false })\" && hyprctl dispatch \"hl.dsp.focus({ window = '" + fen + "' })\""]);
        } else {
            t.activate();
        }
    }

    function lecteurActif() {
        const lecteurs = Mpris.players.values;
        for (const p of lecteurs)
            if (p.isPlaying)
                return p;
        return lecteurs.length > 0 ? lecteurs[0] : null;
    }

    function executer(commande) {
        Quickshell.execDetached(commande);
    }

    function lancerEntree(e) {
        if (!e || !e.command)
            return;
        if (e.runInTerminal)
            executer(["uwsm", "app", "--", "foot", "-e"].concat(e.command));
        else
            executer(["uwsm", "app", "--"].concat(e.command));
    }

    function lancerTuile(t) {
        const a = t.action || {};
        const cible = a.cible || "";
        switch (a.type) {
        case "app": {
            const e = DesktopEntries.byId(cible) || DesktopEntries.heuristicLookup(cible);
            if (e) lancerEntree(e);
            else executer(["uwsm", "app", "--", "sh", "-c", cible]);
            break;
        }
        case "url":
        case "dossier":
        case "fichier":
            executer(["xdg-open", cible]);
            break;
        case "commande":
            executer(["sh", "-c", cible]);
            break;
        case "routine":
            executer(["notify-send", "Foyer", "Les routines arrivent dans une prochaine version (« " + cible + " »)."]);
            break;
        default:
            executer(["notify-send", "Foyer", "Action inconnue pour la tuile « " + (t.nom || "?") + " »."]);
        }
    }

    function activer(r) {
        if (!r)
            return;
        switch (r.genre) {
        case "calcul":
            executer(["wl-copy", r.valeur]);
            break;
        case "app":
            lancerEntree(r.donnee);
            break;
        case "tuile":
            lancerTuile(r.donnee);
            break;
        case "reglage":
            if (r.valeur === "personnaliser")
                ouvrirPersonnaliser();
            else if (r.valeur === "applications-toutes")
                ouvrirApplications();
            else if (r.valeur === "logitheque")
                ouvrirVue("logitheque");
            else
                ouvrirReglages(r.valeur);
            return;
        case "fenetre":
            montrerFenetre(r.donnee);
            break;
        case "caractere":
            // Copié, puis tapé dans la fenêtre d'avant une fois le hub fermé.
            executer(["sh", "-c", 'printf %s "$1" | wl-copy; sleep 0.3; command -v wtype >/dev/null && wtype -- "$1"', "_", r.valeur]);
            break;
        case "action":
            if (r.valeur === "caracteres") {
                ouvrirCaracteres();
                return;
            }
            if (r.valeur === "modifier-hub") {
                modifier();
                return;
            }
            if (r.valeur === "bureau-mode") {
                recherche.text = "";
                basculerBureau();
                return;
            }
            if (r.valeur === "arret") {
                actionBas("arret");
                return;
            }
            if (r.valeur === "deroulant") {
                ouvert = false;
                Quickshell.execDetached([home + "/.local/share/foyer/bin/foyer-deroulant"]);
                return;
            }
            if (r.valeur === "pressepapier") {
                recherche.text = "";
                ouvrirVue("pressepapier");
                return;
            }
            if (r.valeur === "stockage") {
                ouvrirReglages("systeme");
                return;
            }
            if (hub.pastille) {
                if (r.valeur === "eveille") hub.pastille.eveille = !hub.pastille.eveille;
                else if (r.valeur === "capture") Quickshell.execDetached(["sh", "-c", "sleep 0.4; exec " + hub.home + "/.local/share/foyer/bin/foyer-capture"]);
                else if (r.valeur === "enregistrer") Qt.callLater(() => hub.pastille.enregistrer(false));
                else if (r.valeur === "enregistrer-zone") Qt.callLater(() => hub.pastille.enregistrer(true));
                else if (r.valeur === "projection") Qt.callLater(() => hub.pastille.projection());
                else if (r.valeur === "maj") hub.pastille.mettreAJour();
            }
            break;
        case "fichier":
        case "web":
            executer(["xdg-open", r.valeur]);
            break;
        }
        hub.ouvert = false;
    }

    // --- Clavier ------------------------------------------------------------
    // --- Mode édition au clavier ----------------------------------------------
    // Rien ne change à la souris. Au clavier : flèches = choisir un module ;
    // Entrée = le prendre (flèches = le déplacer, Maj+←/→ = plus ou moins large,
    // + / − = plus ou moins haut), Entrée ou Échap = le poser ; Suppr = tiroir.
    property string choisiClavier: ""
    property bool tenuClavier: false
    function clavierEdition(sens, mods) {
        const liste = Disposition.ordre(disp).filter(c => modules[c] && modules[c].visible);
        if (!liste.length)
            return true;
        if (choisiClavier === "" || liste.indexOf(choisiClavier) < 0) {
            choisiClavier = liste[0];
            tenuClavier = false;
            return true;
        }
        if (tenuClavier) {
            const t = tailleDe(choisiClavier);
            if ((mods & Qt.ShiftModifier) && (sens === "g" || sens === "d"))
                changerTaille(choisiClavier, t.h, t.l + (sens === "d" ? 1 : -1), true);
            else
                appliquer(Disposition.deplacer(disp, choisiClavier, sens), true);
            return true;
        }
        // Choisir : ←/→ dans l'ordre de lecture, ↑/↓ d'une ligne à l'autre
        const i = liste.indexOf(choisiClavier);
        if (sens === "g" || sens === "d") {
            choisiClavier = liste[Math.max(0, Math.min(liste.length - 1, i + (sens === "d" ? 1 : -1)))];
        } else {
            const r = disp.rangees.findIndex(x => x.indexOf(choisiClavier) >= 0);
            for (let k = r + (sens === "b" ? 1 : -1); k >= 0 && k < disp.rangees.length; k += (sens === "b" ? 1 : -1)) {
                const cible = disp.rangees[k].find(c => liste.indexOf(c) >= 0);
                if (cible) {
                    choisiClavier = cible;
                    break;
                }
            }
        }
        const m = modules[choisiClavier];
        if (m)
            defileur.contentY = Math.max(0, Math.min(defileur.contentHeight - defileur.height, m.y + zoneModules.y - 60));
        return true;
    }
    function toucheEdition(event) {
        if (!edition || choisiClavier === "")
            return false;
        const t = tailleDe(choisiClavier);
        if (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal) {
            changerTaille(choisiClavier, t.h + 1, t.l, true);
            return true;
        }
        if (event.key === Qt.Key_Minus) {
            changerTaille(choisiClavier, t.h - 1, t.l, true);
            return true;
        }
        return false;
    }

    function bas() {
        if (edition)
            return clavierEdition("b", 0);
        if (enRecherche) {
            selection = Math.min(selection + 1, resultats.length - 1);
            return;
        }
        const nT = nbTuiles, nF = afficherFenetres ? fenetresVisibles.length : 0;
        if (nT + nF === 0)
            return;
        if (curseur < 0) {
            curseur = 0;
        } else if (curseur < nT) {
            const ligne = Math.floor(curseur / colonnes);
            const derniere = Math.floor((nT - 1) / colonnes);
            if (curseur + colonnes < nT) curseur += colonnes;
            else if (ligne < derniere) curseur = nT - 1;
            else if (nF > 0) curseur = nT;
        } else if (curseur < nT + nF - 1) {
            curseur++;
        }
    }

    function haut() {
        if (edition)
            return clavierEdition("h", 0);
        if (enRecherche) {
            selection = Math.max(selection - 1, 0);
            return;
        }
        const nT = nbTuiles;
        if (curseur < 0)
            return;
        if (curseur > nT) curseur--;
        else if (curseur === nT) curseur = nT - 1;
        else curseur = curseur - colonnes >= 0 ? curseur - colonnes : -1;
    }

    function lateral(sens, mods) {
        if (edition)
            return clavierEdition(sens < 0 ? "g" : "d", mods || 0);
        if (vue === "calendrier") {
            vueCalendrier.decaler(sens);
            return true;
        }
        if (enRecherche || curseur < 0 || curseur >= nbTuiles)
            return false;
        curseur = Math.max(0, Math.min(nbTuiles - 1, curseur + sens));
        return true;
    }

    function valider() {
        if (edition) {
            if (choisiClavier !== "")
                tenuClavier = !tenuClavier;
            return;
        }
        if (enRecherche) {
            activer(resultats[selection]);
        } else if (curseur >= 0 && curseur < nbTuiles) {
            lancerTuile(tuiles[curseur]);
            ouvert = false;
        } else if (curseur >= nbTuiles) {
            const f = fenetresVisibles[curseur - nbTuiles];
            if (f) {
                montrerFenetre(f.fenetre);
                ouvert = false;
            }
        }
    }

    function fermerChoix() {
        if (edition) {
            if (choisiClavier !== "" && !Disposition.CATALOGUE[choisiClavier].fixe) {
                retirerModule(choisiClavier);
                choisiClavier = "";
                tenuClavier = false;
            }
            return true;
        }
        if (enRecherche || curseur < nbTuiles)
            return false;
        const f = fenetresVisibles[curseur - nbTuiles];
        if (f)
            f.fenetre.close();
        return true;
    }

    function echap() {
        if (bulleRapide.visible) {
            bulleRapide.fermer();
            return;
        }
        if (menuHub.visible) {
            menuHub.visible = false;
            return;
        }
        if (edition) {
            if (tenuClavier)
                tenuClavier = false;        // poser le module tenu
            else
                actionEdition("terminer");
            return;
        }
        if (["applications", "mixeur", "radio", "calculatrice", "meteo", "logitheque", "pressepapier"].includes(vue)) {
            vue = "accueil";
            recherche.forceActiveFocus();
        }
        else if (vue === "reglages")
            vueReglages.retour();
        else if (vue === "calendrier")
            vue = "accueil";
        else
            ouvert = false;
    }

    // --- Icônes -------------------------------------------------------------
    function chemin(icone) {
        if (!icone) return "";
        // Chaîne vide si l'icône n'existe pas : la tuile affiche alors l'initiale.
        return IconesApps.chemin(icone);
    }

    function iconeTuile(t) {
        // Lire la liste des applications fait recalculer l'icône quand elle se
        // remplit : au démarrage, elle est encore vide (avant, la vue Applications,
        // créée tout de suite, la chargeait plus tôt ; elle est maintenant différée).
        const lues = DesktopEntries.applications.values.length;
        const a = t.action || {};
        if ((!t.icone || t.icone === "auto") && a.type === "app") {
            const e = DesktopEntries.byId(a.cible) || DesktopEntries.heuristicLookup(a.cible);
            if (e && e.icon) return e.icon;
        }
        return t.icone || "";
    }

    function estGlyphe(icone) {
        return icone && [...icone].length <= 2;
    }

    // --- Calendrier (interne pour l'instant) --------------------------------
    // Hauteur du hub au moment d'ouvrir le calendrier : le calendrier tient dedans
    // (il se réduit au besoin) au lieu d'agrandir le hub jusqu'au bord de l'écran.
    readonly property real hauteurAccueil: Math.min(Math.max(540, vueAccueil.implicitHeight), hub.height - 120)
    function ouvrirReglages(rubrique) {
        recherche.text = "";
        vue = "reglages";
        vueReglages.ouvrir(rubrique);
    }
    // « personnaliser » : la disposition du hub, en bas de Réglages › Thème
    function ouvrirPersonnaliser() {
        ouvrirReglages("theme");
        Qt.callLater(() => vueReglages.versLeBas());
        attenteBas.restart();
    }
    Timer {
        id: attenteBas
        interval: Theme.duree + 300
        onTriggered: vueReglages.versLeBas()
    }
    function ouvrirCaracteres() {
        vue = "accueil";
        recherche.text = ":";
        recherche.cursorPosition = 1;
        recherche.forceActiveFocus();
    }
    function ouvrirApplications() {
        recherche.text = "";
        vue = "applications";
        vueApplications.ouvrir();
    }
    // Vues de l'atelier : mixeur, radio, calculatrice, météo
    function ouvrirVue(nom) {
        vue = nom;
        const v = ({ mixeur: vueMixeur, radio: vueRadio, calculatrice: vueCalcul, meteo: vueMeteo, logitheque: vueLogitheque, pressepapier: vuePressePapier })[nom];
        if (v)
            Qt.callLater(() => v.ouvrir());
        if (nom === "meteo" && !meteo) {
            lectureMeteo.derniere = Date.now();
            lectureMeteo.running = true;
        }
    }
    function ouvrirCalendrier() {
        vue = "calendrier";
        vueCalendrier.ouvrir();
    }
    // Mode du bureau actuel (tuiles ou flottant), réglé par bin/foyer-bureaux
    property var modesBureaux: ({ defaut: "tuiles", modes: {} })
    readonly property int bureauActuel: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property bool bureauFlottant: (modesBureaux.modes[String(bureauActuel)] || modesBureaux.defaut) === "flottant"
    FileView {
        path: hub.home + "/.config/foyer/bureaux.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text());
                hub.modesBureaux = { defaut: d.defaut || "tuiles", modes: d.modes || {} };
            } catch (e) {}
        }
    }
    // Une demande de mot de passe (polkit : installation depuis la Logithèque,
    // réglage système…) s'ouvre en fenêtre normale, donc SOUS le hub, qui est au
    // premier plan. Le hub s'efface pour la laisser visible.
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name !== "openwindow" || !hub.ouvert)
                return;
            const classe = String(ev.data).split(",")[2] || "";
            if (/polkit|authentication-agent/i.test(classe))
                hub.ouvert = false;
        }
    }

    function basculerBureau() {
        executer([home + "/.local/share/foyer/bin/foyer-bureaux", "basculer", String(bureauActuel)]);
    }

    // « foyer mesure » : chronométrage de l'ouverture, de la recherche et des vues
    MesureHub {
        id: mesureHub
        hub: soiMeme
    }
    function mesurer() {
        mesureHub.lancer();
    }
    function taperRecherche(t) {
        recherche.text = t;
    }

    // --- Interface ----------------------------------------------------------
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.14)
        MouseArea {
            anchors.fill: parent
            onClicked: hub.ouvert = false
        }
    }

    Rectangle {
        id: panneau
        property real apparition: 1
        // Position (mode édition) : au centre, panneau gauche ou droit sur toute la
        // hauteur, store du haut (large et bas), ou large en deux colonnes. Les autres
        // vues (réglages, applications…) gardent la largeur habituelle.
        readonly property real largeurHabituelle: Math.min(Theme.retro ? 760 : 720, hub.width - 48)
        width: hub.vue !== "accueil" ? largeurHabituelle
            : (hub.lateral ? Math.min(500, hub.width - 32)
            : (hub.position === "store" ? Math.min(hub.width * 0.84, 1600)
            : (hub.position === "large" ? Math.min(hub.width * 0.76, 1440) : largeurHabituelle)))
        x: hub.position === "gauche" ? 16 : (hub.position === "droite" ? hub.width - width - 16 : (hub.width - width) / 2)
        Behavior on width {
            enabled: hub.ouvert
            NumberAnimation { duration: Theme.duree * 0.6; easing.type: Easing.OutCubic }
        }
        // Vues compactes (mixeur, radio, calculatrice, météo) : le panneau prend
        // leur hauteur, sans grand vide en dessous.
        readonly property var vueCompacte: ({ mixeur: vueMixeur, radio: vueRadio, calculatrice: vueCalcul, meteo: vueMeteo })[hub.vue] || null
        height: hub.lateral ? hub.height - 32
            : Math.min((hub.vue === "accueil" ? vueAccueil.implicitHeight : (vueCompacte ? Math.min(vueCompacte.implicitHeight + 10, hub.hauteurAccueil) : hub.hauteurAccueil)) + 52,
                       hub.position === "store" && hub.vue === "accueil" && !hub.edition ? hub.height * 0.72 : hub.height - y - 16)
        y: hub.lateral ? 16 : (hub.position === "store" ? 0 : Math.max(24, Math.min(48, hub.height * 0.05)))
        radius: Theme.arrondiPanneau
        topLeftRadius: hub.position === "store" ? 0 : Theme.arrondiPanneau
        topRightRadius: hub.position === "store" ? 0 : Theme.arrondiPanneau
        color: Theme.panneau
        border.width: 1
        border.color: Theme.bordTouche
        clip: true
        transform: [
            Scale {
                id: echelle
                origin.x: panneau.width / 2
                origin.y: panneau.height / 2
            },
            Translate {
                id: decalage
            }
        ]

        // Ouverture des panneaux de côté et du store : ils glissent depuis le bord.
        ParallelAnimation {
            id: entree
            NumberAnimation {
                target: decalage
                property: "x"
                from: hub.position === "gauche" ? -panneau.width - 24 : (hub.position === "droite" ? panneau.width + 24 : 0)
                to: 0
                duration: 240
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: decalage
                property: "y"
                from: hub.position === "store" ? -panneau.height : 0
                to: 0
                duration: 240
                easing.type: Easing.OutCubic
            }
        }

        // Ouverture au centre (autres thèmes) : léger zoom et fondu, 0,17 s.
        // Échelle et opacité seulement : rien n'est remis en page pendant l'animation.
        ParallelAnimation {
            id: ouvertureDouce
            NumberAnimation { target: echelle; property: "xScale"; from: 0.97; to: 1; duration: 170; easing.type: Easing.OutCubic }
            NumberAnimation { target: echelle; property: "yScale"; from: 0.97; to: 1; duration: 170; easing.type: Easing.OutCubic }
            NumberAnimation { target: panneau; property: "opacity"; from: 0; to: 1; duration: 130; easing.type: Easing.OutQuad }
        }

        // Ouverture « mise sous tension » (thème Atelier) : une ligne lumineuse
        // s'étire, s'ouvre en hauteur, puis le contenu apparaît.
        SequentialAnimation {
            id: allumage
            ScriptAction {
                script: {
                    echelle.xScale = 0.3;
                    echelle.yScale = 0.006;
                    eclair.opacity = 0.95;
                    panneau.apparition = 0;
                }
            }
            // Environ 0,3 s en tout : le contenu apparaît pendant l'ouverture.
            NumberAnimation { target: echelle; property: "xScale"; to: 1; duration: 90; easing.type: Easing.OutCubic }
            ParallelAnimation {
                NumberAnimation { target: echelle; property: "yScale"; to: 1; duration: 150; easing.type: Easing.OutBack; easing.overshoot: 0.6 }
                NumberAnimation { target: eclair; property: "opacity"; to: 0; duration: 200 }
                SequentialAnimation {
                    PauseAnimation { duration: 70 }
                    NumberAnimation { target: panneau; property: "apparition"; to: 1; duration: 120 }
                }
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: Theme.duree
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton && hub.vue === "accueil")
                    menuHub.montrer(Qt.point(mouse.x, mouse.y));
                else
                    menuHub.visible = false;
            }
        }

        // Vue d'accueil dans une zone qui défile si l'écran est trop petit
        // (portable 1366×768 avec beaucoup de fenêtres ouvertes).
        Flickable {
            id: defileur
            objectName: "defileur"
            anchors.fill: parent
            contentHeight: vueAccueil.implicitHeight + 52
            interactive: hub.vue === "accueil" && contentHeight > height && hub.glisse === "" && hub.redim === "" && hub.tuileGlissee < 0
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            visible: vueAccueil.opacity > 0

            // ===================== Vue d'accueil =====================
            // Des modules placés d'après disposition.json (Disposition.js) : lignes de
            // 1 à 3 modules côte à côte, tailles par crans. Mode édition : on les glisse.
            ColumnLayout {
                id: vueAccueil
                x: 28
                y: 26
                width: parent.width - 56
                spacing: 18
                opacity: (hub.vue === "accueil" ? 1 : 0) * panneau.apparition
                visible: opacity > 0
                Behavior on opacity {
                    NumberAnimation { duration: Theme.duree * 0.7 }
                }

                BarreEdition {
                    hub: soiMeme
                }

                Item {
                    id: zoneModules
                    objectName: "zoneModules"
                    Layout.fillWidth: true
                    implicitHeight: hub.geo.hauteur
                    onWidthChanged: hub.replacer()

                    // Clic droit dans le hub : « Modifier le hub »
                    MouseArea {
                        anchors.fill: parent
                        z: -1
                        acceptedButtons: Qt.RightButton
                        onClicked: mouse => menuHub.montrer(mapToItem(panneau, mouse.x, mouse.y))
                    }

                    ModuleHub {
                        id: modEntete
                        cle: "entete"
                        racine: hub
                        // Petit : en-tête compacte ; grand : grande horloge centrée
                        readonly property string style: cran === 0 ? "compacte" : (cran === 2 ? "centree" : hub.entete)
                        // En-tête « atelier » : marque et LED, grande heure en chiffres, date
                        // cliquable (calendrier) et batterie en segments.
                        RowLayout {
                            visible: Theme.retro
                            Layout.fillWidth: true
                            spacing: 16
                            ColumnLayout {
                                // Très étroit : « FOYER » s'efface (l'horloge et l'arrêt restent)
                                visible: modEntete.cran > 0 || modEntete.width >= 290
                                spacing: 5
                                Layout.alignment: Qt.AlignBottom
                                Layout.bottomMargin: 4
                                Row {
                                    spacing: 8
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 8
                                        height: 8
                                        radius: 4
                                        color: Theme.accent
                                    }
                                    Text {
                                        text: "FOYER"
                                        color: Theme.encre
                                        font.family: Theme.policeMono
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        font.letterSpacing: 3
                                    }
                                }
                                Text {
                                    visible: modEntete.cran > 0
                                    text: Langue.t("BUREAU ") + (Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1)
                                    color: Theme.etiquette
                                    font.family: Theme.policeMono
                                    font.pixelSize: 10
                                    font.letterSpacing: 1.5
                                }
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: Qt.formatDateTime(hub.maintenant, "HH:mm")
                                color: Theme.encre
                                font.family: Theme.policeMono
                                // Taille du cran, réduite si l'en-tête est étroite : la date et
                                // la batterie, à droite, gardent leur place.
                                font.pixelSize: Math.min([36, 60, 88][modEntete.cran],
                                                         Math.max(28, (modEntete.width - 160 - (modEntete.cran > 0 ? 150 : 0)) / 2.9))
                                font.weight: Font.Medium
                                font.letterSpacing: modEntete.cran === 0 ? -1.5 : -3
                            }
                            ColumnLayout {
                                visible: modEntete.cran > 0
                                spacing: 6
                                Layout.alignment: Qt.AlignBottom
                                Layout.bottomMargin: 6
                                Layout.minimumWidth: 120
                                Text {
                                    Layout.alignment: Qt.AlignRight
                                    text: Qt.locale(Langue.locale).toString(hub.maintenant, "ddd d MMM").replace(/\./g, "").toUpperCase()
                                    color: zoneDateRetro.containsMouse ? Theme.accentClair : Theme.encre
                                    font.family: Theme.policeMono
                                    font.pixelSize: 12
                                    font.letterSpacing: 2
                                    MouseArea {
                                        id: zoneDateRetro
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: hub.ouvrirCalendrier()
                                    }
                                }
                                Row {
                                    Layout.alignment: Qt.AlignRight
                                    spacing: 3
                                    visible: UPower.displayDevice && UPower.displayDevice.isLaptopBattery
                                    readonly property real niveau: UPower.displayDevice ? UPower.displayDevice.percentage : 0
                                    Repeater {
                                        model: 5
                                        delegate: Rectangle {
                                            required property int index
                                            width: 9
                                            height: 12
                                            radius: 2
                                            color: index < Math.ceil(parent.niveau * 5) ? (parent.niveau < 0.15 ? Theme.zoneRouge : Theme.encre) : Theme.ledEteinte
                                        }
                                    }
                                    Text {
                                        leftPadding: 4
                                        text: Math.round(parent.niveau * 100) + "%" + (UPower.onBattery ? "" : " ⚡")
                                        color: Theme.etiquette
                                        font.family: Theme.policeMono
                                        font.pixelSize: 11
                                    }
                                }
                            }
                            BoutonArret {
                                hub: soiMeme
                                Layout.alignment: Qt.AlignTop
                            }
                        }

                        // En-tête « compacte » : petite heure, date cliquable, batterie
                        RowLayout {
                            visible: !Theme.retro && modEntete.style === "compacte"
                            Layout.fillWidth: true
                            spacing: 14
                            Text {
                                text: Qt.formatDateTime(hub.maintenant, "HH:mm")
                                color: Theme.texte
                                font.family: Theme.police
                                font.pixelSize: modEntete.cran === 0 ? 26 : 34
                                font.weight: Font.Bold
                                font.letterSpacing: -1.2
                            }
                            DateCliquable {
                                Layout.fillWidth: true
                                date: hub.maintenant
                                onClic: hub.ouvrirCalendrier()
                            }
                            Batterie {}
                            BoutonArret { hub: soiMeme }
                        }

                        // En-tête « ligne » : date à gauche, heure au centre, batterie à droite
                        Item {
                            visible: !Theme.retro && modEntete.style === "ligne"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 62
                            DateCliquable {
                                anchors.left: parent.left
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 8
                                date: hub.maintenant
                                onClic: hub.ouvrirCalendrier()
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                text: Qt.formatDateTime(hub.maintenant, "HH:mm")
                                color: Theme.texte
                                font.family: Theme.police
                                font.pixelSize: 60
                                font.weight: Font.Bold
                                font.letterSpacing: -2.4
                            }
                            Batterie {
                                anchors.right: arretLigne.left
                                anchors.rightMargin: 10
                                anchors.verticalCenter: arretLigne.verticalCenter
                            }
                            BoutonArret {
                                id: arretLigne
                                hub: soiMeme
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 4
                            }
                        }

                        // En-tête « centrée » : grande heure, date et batterie dessous
                        ColumnLayout {
                            visible: !Theme.retro && modEntete.style === "centree"
                            Layout.fillWidth: true
                            spacing: 4
                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 0
                                BoutonArret {
                                    hub: soiMeme
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: Qt.formatDateTime(hub.maintenant, "HH") + "<font color='" + Theme.accent + "'>:</font>" + Qt.formatDateTime(hub.maintenant, "mm")
                                textFormat: Text.StyledText
                                color: Theme.texte
                                font.family: Theme.police
                                font.pixelSize: modEntete.cran === 2 ? 100 : 80
                                font.weight: Font.Bold
                                font.letterSpacing: -3
                            }
                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 10
                                DateCliquable {
                                    majuscules: true
                                    date: hub.maintenant
                                    onClic: hub.ouvrirCalendrier()
                                }
                                Batterie {}
                            }
                        }
                    }
                    ModuleHub {
                        id: modRecherche
                        cle: "recherche"
                        racine: hub
                        // Barre de recherche
                        TextField {
                            id: recherche
                            Layout.fillWidth: true
                            Layout.preferredHeight: (Theme.retro ? [40, 48, 60] : [46, 58, 68])[modRecherche.cran]
                            readOnly: hub.edition
                            placeholderText: Theme.retro ? Langue.t("CHERCHER — APPLI, RÉGLAGE, CALCUL, « : » POUR LES EMOJIS") : Langue.t("Rechercher")
                            placeholderTextColor: Theme.discret
                            color: Theme.texte
                            font.family: Theme.policeDonnees
                            font.pixelSize: Theme.retro ? 15 : 21
                            font.letterSpacing: Theme.retro ? 0.5 : 0
                            leftPadding: Theme.retro ? 40 : 52
                            background: Rectangle {
                                radius: Theme.retro ? 12 : 18
                                color: Theme.fondCreux
                                border.width: recherche.activeFocus && hub.curseur < 0 ? 2 : 1
                                border.color: recherche.activeFocus && hub.curseur < 0 ? Theme.accent : (Theme.retro ? Qt.darker(Theme.creux, 1.08) : Theme.trait)
                                // Ombre intérieure (en creux)
                                Rectangle {
                                    visible: Theme.retro
                                    x: 1
                                    y: 1
                                    width: parent.width - 2
                                    height: 3
                                    radius: parent.radius
                                    color: Qt.rgba(0.16, 0.14, 0.10, 0.10)
                                }
                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: Theme.retro ? 16 : 20
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Theme.retro ? "▸" : "⌕"
                                    color: Theme.retro ? Theme.accentTexte : Theme.discret
                                    font.pixelSize: Theme.retro ? 16 : 24
                                    font.weight: Font.Bold
                                }
                            }
                            onTextChanged: {
                                hub.resultats = hub.chercher(text);
                                hub.selection = 0;
                                hub.curseur = -1;
                                delaiFichiers.restart();
                            }
                            Keys.onEscapePressed: hub.echap()
                            Keys.onDownPressed: hub.bas()
                            Keys.onUpPressed: hub.haut()
                            Keys.onTabPressed: hub.bas()
                            Keys.onBacktabPressed: hub.haut()
                            Keys.onLeftPressed: event => event.accepted = hub.lateral(-1, event.modifiers)
                            Keys.onRightPressed: event => event.accepted = hub.lateral(1, event.modifiers)
                            Keys.onPressed: event => {
                                if (hub.toucheEdition(event))
                                    event.accepted = true;
                            }
                            Keys.onDeletePressed: event => event.accepted = hub.fermerChoix()
                            Keys.onReturnPressed: hub.valider()
                            Keys.onEnterPressed: hub.valider()
                        }

                        // Résultats : la zone s'ouvre et pousse le reste vers le bas
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: hub.enRecherche ? listeResultats.implicitHeight : 0
                            Layout.topMargin: hub.enRecherche ? 12 : 0
                            clip: true
                            opacity: hub.enRecherche ? 1 : 0
                            // Pas d'animation de hauteur ici : elle refaisait le placement
                            // de tous les modules à chaque image pendant la frappe. La
                            // hauteur change d'un coup, les modules du dessous glissent
                            // (x/y animés, sans recalcul de mise en page) et les
                            // résultats apparaissent en fondu.
                            Behavior on opacity {
                                NumberAnimation { duration: Theme.duree * 0.6 }
                            }

                            ColumnLayout {
                                id: listeResultats
                                width: parent.width
                                spacing: 2

                                Repeater {
                                    model: hub.resultats
                                    delegate: ColumnLayout {
                                        id: res
                                        required property var modelData
                                        required property int index
                                        readonly property bool choisi: index === hub.selection
                                        Layout.fillWidth: true
                                        spacing: 2

                                        Text {
                                            visible: res.index === 0 || hub.resultats[res.index - 1].groupe !== res.modelData.groupe
                                            text: res.modelData.groupe.toUpperCase()
                                            color: Theme.discret
                                            font.family: Theme.police
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                            font.letterSpacing: 1.6
                                            Layout.leftMargin: 10
                                            Layout.topMargin: res.index === 0 ? 2 : 10
                                            Layout.bottomMargin: 2
                                        }

                                        Rectangle {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 46
                                            radius: Theme.arrondiLigne
                                            color: res.choisi ? Theme.carteChoisie : (zoneRes.containsMouse ? Theme.carte : "transparent")
                                            border.width: res.choisi ? 2 : 0
                                            border.color: Theme.accent

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 12
                                                anchors.rightMargin: 14
                                                spacing: 12
                                                Item {
                                                    Layout.preferredWidth: 26
                                                    Layout.preferredHeight: 26
                                                    Rectangle {
                                                        anchors.fill: parent
                                                        visible: res.modelData.genre === "calcul" || res.modelData.genre === "web"
                                                        radius: 8
                                                        color: res.modelData.genre === "calcul" ? Theme.accent : Theme.bouton
                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: res.modelData.genre === "calcul" ? "=" : "↗"
                                                            color: res.modelData.genre === "calcul" ? Theme.surAccent : Theme.texte
                                                            font.pixelSize: 14
                                                            font.weight: Font.Bold
                                                        }
                                                    }
                                                    Text {
                                                        anchors.centerIn: parent
                                                        visible: res.modelData.genre !== "calcul" && res.modelData.genre !== "web" && hub.estGlyphe(res.modelData.icone)
                                                        text: res.modelData.icone
                                                        font.pixelSize: 20
                                                    }
                                                    Icone {
                                                        anchors.centerIn: parent
                                                        visible: !!res.modelData.trace
                                                        trace: res.modelData.trace || ""
                                                        taille: 22
                                                        couleur: Theme.accentClair
                                                    }
                                                    Image {
                                                        anchors.fill: parent
                                                        visible: !res.modelData.trace && res.modelData.genre !== "calcul" && res.modelData.genre !== "web" && !hub.estGlyphe(res.modelData.icone)
                                                        source: visible ? hub.chemin(res.modelData.icone) : ""
                                                        sourceSize.width: 26
                                                        sourceSize.height: 26
                                                    }
                                                }
                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 1
                                                    Text {
                                                        text: Langue.t(res.modelData.nom)
                                                        color: Theme.texte
                                                        font.family: Theme.police
                                                        font.pixelSize: 15
                                                        font.weight: Font.Medium
                                                        elide: Text.ElideRight
                                                        Layout.fillWidth: true
                                                    }
                                                    // Passage du document où les mots ont été trouvés
                                                    Text {
                                                        visible: !!res.modelData.extrait
                                                        text: res.modelData.extrait || ""
                                                        color: Theme.discret
                                                        font.family: Theme.police
                                                        font.pixelSize: 11
                                                        elide: Text.ElideRight
                                                        Layout.fillWidth: true
                                                    }
                                                }
                                                Text {
                                                    text: Langue.t(res.modelData.detail)
                                                    color: Theme.discret
                                                    font.family: Theme.police
                                                    font.pixelSize: 12
                                                    elide: Text.ElideMiddle
                                                    Layout.maximumWidth: 260
                                                }
                                            }
                                            // Clic droit : épingler au hub (appli, fichier, dossier, site)
                                            MouseArea {
                                                id: zoneRes
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                                onClicked: mouse => {
                                                    if (mouse.button === Qt.RightButton)
                                                        hub.epinglerResultat(res.modelData);
                                                    else
                                                        hub.activer(res.modelData);
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    ModuleHub {
                        id: modTouches
                        cle: "touches"
                        racine: hub
                        contenuVivant: true
                        // Colonnes selon la largeur du module et la taille des touches
                        readonly property int colonnesTouches: Math.max(3, Math.min(10, Math.floor((width + 10) / ((Theme.retro ? [58, 84, 104] : [56, 80, 108])[cran] + 10))))
                        // Tuiles en touches (thème Atelier) : la LED s'allume quand
                        // l'application a une fenêtre ouverte.
                        // Rangées centrées dans la carte, la dernière aussi (GrilleCentree)
                        GrilleCentree {
                            id: grilleRetro
                            visible: Theme.retro && hub.tuiles.length > 0
                            objectName: "grilleRetro"
                            Layout.fillWidth: true
                            colonnes: hub.colonnes
                            nombre: hub.tuiles.length
                            largeurCase: Math.max(40, (modTouches.width - 10 * (hub.colonnes - 1)) / hub.colonnes)
                            Repeater {
                                model: hub.tuiles
                                delegate: Item {
                                    id: touchetuile
                                    required property var modelData
                                    required property int index
                                    readonly property string icone: hub.iconeTuile(modelData)
                                    readonly property string cible: ((modelData.action || {}).cible || "").toLowerCase()
                                    readonly property bool ouverte: (modelData.action || {}).type === "app" && hub.fenetres.some(f => {
                                        const id = (f.fenetre.appId || "").toLowerCase();
                                        return id !== "" && (id === touchetuile.cible || touchetuile.cible.endsWith(id) || id.endsWith(touchetuile.cible));
                                    })
                                    x: grilleRetro.xDe(index)
                                    y: grilleRetro.yDe(index)
                                    width: grilleRetro.case_
                                    implicitHeight: colTouche.implicitHeight
                                    opacity: hub.tuileGlissee === index && hub.genreGlisse === "tuile" ? 0.4 : 1
                                    ColumnLayout {
                                    id: colTouche
                                    width: parent.width
                                    spacing: 7
                                    Touche {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: [48, 72, 88][modTouches.cran]
                                        initiale: (touchetuile.modelData.nom || "?").charAt(0).toUpperCase()
                                        arrondi: 14
                                        led: true
                                        allumee: touchetuile.ouverte
                                        choisie: hub.curseur === touchetuile.index
                                        sombre: (touchetuile.modelData.action || {}).type === "commande"
                                        image: hub.estGlyphe(touchetuile.icone) ? "" : hub.chemin(touchetuile.icone)
                                        glyphe: hub.estGlyphe(touchetuile.icone) ? touchetuile.icone : ""
                                        tailleIcone: [22, 30, 36][modTouches.cran]
                                        onClic: {
                                            hub.lancerTuile(touchetuile.modelData);
                                            hub.ouvert = false;
                                        }
                                    }
                                    Text {
                                        visible: modTouches.cran > 0
                                        Layout.preferredWidth: grilleRetro.case_
                                        horizontalAlignment: Text.AlignHCenter
                                        text: Langue.t(touchetuile.modelData.nom || "").toUpperCase()
                                        color: Theme.etiquette
                                        font.family: Theme.policeMono
                                        font.pixelSize: modTouches.cran === 2 ? 11 : 10
                                        font.letterSpacing: 0.5
                                        // Deux lignes au plus : « METTRE À JOUR » ne se coupe plus
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        lineHeight: 0.95
                                        elide: Text.ElideRight
                                    }
                                    }
                                    TuileEdition {
                                        anchors.fill: parent
                                        racine: hub
                                        index: touchetuile.index
                                        grille: grilleRetro
                                    }
                                }
                            }
                        }

                        // Tuiles
                        GrilleCentree {
                            id: grilleNormale
                            visible: !Theme.retro && hub.tuiles.length > 0
                            Layout.fillWidth: true
                            colonnes: hub.colonnes
                            nombre: hub.tuiles.length
                            espaceH: 8
                            espaceV: 8

                            Repeater {
                                model: hub.tuiles
                                delegate: Rectangle {
                                    id: tuile
                                    required property var modelData
                                    required property int index
                                    readonly property bool choisie: hub.curseur === index
                                    readonly property string icone: hub.iconeTuile(modelData)
                                    x: grilleNormale.xDe(index)
                                    y: grilleNormale.yDe(index)
                                    width: grilleNormale.case_
                                    height: [64, 96, 120][modTouches.cran]
                                    implicitHeight: height
                                    opacity: hub.tuileGlissee === index && hub.genreGlisse === "tuile" ? 0.4 : 1
                                    radius: Theme.arrondiCarte
                                    color: choisie ? Theme.carteChoisie : Theme.carte
                                    border.width: choisie || zoneTuile.containsMouse ? 2 : 1
                                    border.color: choisie || zoneTuile.containsMouse ? Theme.accent : Theme.trait
                                    scale: zoneTuile.containsMouse ? 1.03 : 1
                                    Behavior on scale {
                                        NumberAnimation { duration: 160 }
                                    }

                                    Column {
                                        anchors.centerIn: parent
                                        spacing: 9
                                        Item {
                                            readonly property real cote: [30, 44, 54][modTouches.cran]
                                            width: cote
                                            height: cote
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            Text {
                                                anchors.centerIn: parent
                                                visible: hub.estGlyphe(tuile.icone)
                                                text: tuile.icone
                                                color: Theme.texte
                                                font.pixelSize: 30
                                            }
                                            Image {
                                                id: imageTuile
                                                anchors.fill: parent
                                                visible: !hub.estGlyphe(tuile.icone)
                                                source: visible ? hub.chemin(tuile.icone) : ""
                                                sourceSize.width: 54
                                                sourceSize.height: 54
                                            }
                                            Rectangle {
                                                anchors.fill: parent
                                                visible: !hub.estGlyphe(tuile.icone) && imageTuile.status !== Image.Ready
                                                radius: 12
                                                color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: (tuile.modelData.nom || "?").charAt(0).toUpperCase()
                                                    color: Theme.accentClair
                                                    font.family: Theme.police
                                                    font.pixelSize: 20
                                                    font.weight: Font.Bold
                                                }
                                            }
                                        }
                                        Text {
                                            visible: modTouches.cran > 0
                                            width: tuile.width - 10
                                            horizontalAlignment: Text.AlignHCenter
                                            text: Langue.t(tuile.modelData.nom || "")
                                            color: Theme.texte
                                            font.family: Theme.police
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            // Nom trop long : plus petit (jusqu'à 9 px) avant d'être coupé
                                            fontSizeMode: Text.HorizontalFit
                                            minimumPixelSize: 9
                                            elide: Text.ElideRight
                                        }
                                    }
                                    MouseArea {
                                        id: zoneTuile
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: {
                                            hub.lancerTuile(tuile.modelData);
                                            hub.ouvert = false;
                                        }
                                    }
                                    TuileEdition {
                                        anchors.fill: parent
                                        racine: hub
                                        index: tuile.index
                                        grille: grilleNormale
                                    }
                                }
                            }
                        }
                    }
                    ModuleHub {
                        id: modMusique
                        cle: "cassette"
                        racine: hub
                        // Lecteur de musique + égaliseur
                        Rectangle {
                            id: musique
                            readonly property var p: hub.lecteur
                            readonly property bool avecEgaliseur: hub.egaliseur && modMusique.cran > 0
                            readonly property real hEgaliseur: modMusique.cran === 2 ? 76 : 44
                            readonly property real cotePochette: modMusique.cran === 2 ? 72 : (modMusique.cran === 0 ? 40 : 48)
                            visible: !Theme.retro && p !== null
                            Layout.fillWidth: true
                            Layout.preferredHeight: cotePochette + 26 + (avecEgaliseur ? hEgaliseur + 10 : 0)
                            radius: Theme.arrondiCarte
                            color: Theme.carte
                            border.width: 1
                            border.color: Theme.trait

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                anchors.rightMargin: 14
                                spacing: 10

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 14
                                    // Étroit : la pochette, puis « suivant », s'effacent avant le titre
                                    Rectangle {
                                        visible: modMusique.width >= 300
                                        Layout.preferredWidth: musique.cotePochette
                                        Layout.preferredHeight: musique.cotePochette
                                        radius: 12
                                        color: Theme.bouton
                                        clip: true
                                        Logo {
                                            anchors.centerIn: parent
                                            visible: pochette.status !== Image.Ready
                                            taille: 20
                                        }
                                        Image {
                                            id: pochette
                                            anchors.fill: parent
                                            source: musique.p ? (musique.p.trackArtUrl || "") : ""
                                            fillMode: Image.PreserveAspectCrop
                                            sourceSize.width: 96
                                            sourceSize.height: 96
                                            asynchronous: true
                                        }
                                    }
                                    ColumnLayout {
                                        spacing: 2
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 70
                                        Text {
                                            text: musique.p ? (musique.p.trackTitle || musique.p.identity || Langue.t("Lecture")) : ""
                                            color: Theme.texte
                                            font.family: Theme.police
                                            font.pixelSize: 15
                                            font.weight: Font.DemiBold
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                        Text {
                                            text: musique.p ? [musique.p.trackArtist, musique.p.identity].filter(s => s).join(" — ") : ""
                                            color: Theme.discret
                                            font.family: Theme.police
                                            font.pixelSize: 13
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                    }
                                    Bouton {
                                        visible: modMusique.width >= 400
                                        glyphe: "⏮"
                                        actif: !!(musique.p && musique.p.canGoPrevious)
                                        onClic: musique.p.previous()
                                    }
                                    Bouton {
                                        glyphe: musique.p && musique.p.isPlaying ? "⏸" : "▶"
                                        rond: true
                                        plein: true
                                        actif: !!(musique.p && musique.p.canTogglePlaying)
                                        onClic: musique.p.togglePlaying()
                                    }
                                    Bouton {
                                        visible: modMusique.width >= 230
                                        glyphe: "⏭"
                                        actif: !!(musique.p && musique.p.canGoNext)
                                        onClic: musique.p.next()
                                    }
                                }

                                // Égaliseur en colonnes (cava) ; à plat si rien ne joue
                                Row {
                                    visible: musique.avecEgaliseur
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: musique.hEgaliseur
                                    spacing: 4
                                    Repeater {
                                        model: hub.nbBarres
                                        delegate: Item {
                                            id: colonne
                                            required property int index
                                            readonly property real niveau: hub.barres.length > index ? hub.barres[index] : 0
                                            width: (parent.width - (hub.nbBarres - 1) * 4) / hub.nbBarres
                                            height: musique.hEgaliseur
                                            Rectangle {
                                                anchors.bottom: parent.bottom
                                                width: parent.width
                                                height: Math.max(3, colonne.niveau * parent.height)
                                                radius: 2
                                                gradient: Gradient {
                                                    GradientStop { position: 0; color: Theme.accentClair }
                                                    GradientStop { position: 0.45; color: Theme.accent }
                                                    GradientStop { position: 1; color: Theme.accentFonce }
                                                }
                                                Behavior on height {
                                                    enabled: !Theme.eco
                                                    NumberAnimation { duration: 70 }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Lecteur cassette (thème Atelier)
                        Cassette {
                            visible: Theme.retro && hub.lecteur !== null
                            cran: modMusique.cran
                            Layout.fillWidth: true
                            lecteur: hub.lecteur
                            actif: hub.ouvert && hub.vue === "accueil"
                        }
                    }
                    ModuleHub {
                        id: modInstruments
                        cle: "instruments"
                        racine: hub
                        // Instruments (thème Atelier) : vumètres, mémoire, touches de l'atelier
                        RowLayout {
                            visible: !hub.enRecherche
                            Layout.fillWidth: true
                            spacing: 12
                            Repeater {
                                // Modèle fixe : une liste recalculée à chaque mesure recréait les deux
                                // vumètres chaque seconde, et l'aiguille sautait sans glisser.
                                model: ["cpu", "gpu"]
                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool cpu: modelData === "cpu"
                                    readonly property var temperature: cpu ? hub.sondes.temp : hub.sondes.tempGpu
                                    readonly property var mesure: ({ nom: cpu ? "CPU" : "GPU", valeur: cpu ? hub.sondes.cpu : hub.sondes.gpu,
                                        detail: temperature !== null && temperature !== undefined ? temperature + " °C" : "" })
                                    Layout.fillWidth: true
                                    implicitHeight: vuInstr.implicitHeight + 20
                                    radius: Theme.arrondiModule
                                    color: Theme.fondModule
                                    border.width: 1
                                    border.color: Theme.bordModule
                                    Vumetre {
                                        id: vuInstr
                                        x: 10
                                        y: 10
                                        width: parent.width - 20
                                        nom: parent.mesure.nom
                                        valeur: parent.mesure.valeur
                                        detail: modInstruments.cran === 0 && modInstruments.width < 420 ? "" : parent.mesure.detail
                                        hauteurCadran: [64, 104, Math.max(104, Math.min(150, width * 0.6))][modInstruments.cran]
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            hub.ouvert = false;
                                            hub.executer(["qs", "-c", "foyer", "ipc", "call", "systeme", "tachesDepuisHub"]);
                                        }
                                    }
                                }
                            }
                            Rectangle {
                                visible: modInstruments.width >= 420
                                Layout.preferredWidth: modInstruments.cran === 0 ? 112 : 132
                                Layout.fillHeight: true
                                radius: Theme.arrondiModule
                                color: Theme.fondModule
                                border.width: 1
                                border.color: Theme.bordModule
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 8
                                    Text {
                                        text: Langue.t("MÉMOIRE")
                                        color: Theme.paleModule
                                        font.family: Theme.policeMono
                                        font.pixelSize: 10
                                        font.letterSpacing: 2
                                    }
                                    Bargraphe {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        vertical: true
                                        sombre: false
                                        segments: 10
                                        seuilRouge: 0.8
                                        valeur: hub.sondes.mem / 100
                                    }
                                    Text {
                                        text: (hub.sondes.memUtilisee / 1073741824).toFixed(1).replace(".", ",") + " / " + Math.round(hub.sondes.memTotale / 1073741824) + Langue.t(" Go")
                                        color: Theme.encreModule
                                        font.family: Theme.policeMono
                                        font.pixelSize: modInstruments.cran === 0 ? 10 : 11
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }
                        }
                    }
                    ModuleHub {
                        id: modBas
                        cle: "bas"
                        racine: hub
                        contenuVivant: true
                        // Touches de l'atelier : mixeur, radio, calcul, météo, envoi,
                        // fenêtres, logithèque. Passent sur deux lignes si c'est étroit.
                        ModAtelier {
                            hub: soiMeme
                            mod: modBas
                        }
                    }
                    ModuleHub {
                        id: modBureaux
                        cle: "bureaux"
                        racine: hub
                        // Raccourcis : toutes les applications, nouveau bureau
                        RowLayout {
                            id: rangBureaux
                            visible: !hub.enRecherche
                            Layout.fillWidth: true
                            spacing: 8
                            // Place prise par les bureaux (étiquette, cases, « + ») : ce qui
                            // reste décide de ce qu'on montre en plus. La touche « flottant »
                            // passe en icône seule avant que quoi que ce soit ne déborde ;
                            // les raccourcis d'applications ne viennent que s'il reste la place.
                            readonly property int nbBureaux: (Hyprland.workspaces ? Hyprland.workspaces.values : []).filter(w => w.id > 0).length
                            readonly property real caseBureau: Theme.retro ? (modBureaux.cran === 2 ? 60 : 52) : (modBureaux.cran === 2 ? 42 : 32)
                            // Cases des bureaux et « + »
                            readonly property real coeur: nbBureaux * (caseBureau + 8) + (modBureaux.cran === 2 ? 44 : 34) + 8
                            readonly property real largeurEtiquette: mesureEtiquette.advanceWidth + 8
                            readonly property real flottantLarge: Theme.retro ? (modBureaux.cran === 2 ? 118 : 104) : 100
                            // D'abord « flottant » en icône, puis l'étiquette « Bureaux » s'efface
                            readonly property bool flottantCompact: largeurEtiquette + coeur + flottantLarge + 8 > width
                            readonly property real largeurFlottant: flottantCompact ? 44 : flottantLarge + 8
                            readonly property bool etiquetteVisible: largeurEtiquette + coeur + largeurFlottant <= width
                            readonly property real base: (etiquetteVisible ? largeurEtiquette : 0) + coeur
                            readonly property real occupe: base + largeurFlottant
                            TextMetrics {
                                id: mesureEtiquette
                                text: Theme.retro ? Langue.t("BUREAUX") : Langue.t("Bureaux")
                                font.family: Theme.policeDonnees
                                font.pixelSize: Theme.retro ? 10 : 12
                                font.letterSpacing: Theme.retro ? 1.5 : 0
                            }
                            readonly property bool placeApplis: modBureaux.cran > 0 && occupe + (Theme.retro ? 158 : 210) <= width
                            readonly property bool placeLogitheque: placeApplis && occupe + (Theme.retro ? 158 + 128 : 210 + 120) <= width
                            Bouton {
                                visible: !Theme.retro && rangBureaux.placeApplis
                                texte: Langue.t("Toutes les applications")
                                onClic: hub.ouvrirApplications()
                            }
                            Bouton {
                                visible: !Theme.retro && rangBureaux.placeLogitheque
                                texte: Langue.t("Logithèque")
                                onClic: hub.ouvrirVue("logitheque")
                            }
                            // Rétro : mêmes touches que le reste du hub (capitales, relief)
                            Touche {
                                visible: Theme.retro && rangBureaux.placeApplis
                                implicitWidth: 150
                                implicitHeight: modBureaux.cran === 2 ? 44 : 34
                                arrondi: 8
                                tailleTexte: 10
                                texte: Langue.t("TOUTES LES APPLIS")
                                onClic: hub.ouvrirApplications()
                            }
                            Touche {
                                visible: Theme.retro && rangBureaux.placeLogitheque
                                implicitWidth: 120
                                implicitHeight: modBureaux.cran === 2 ? 44 : 34
                                arrondi: 8
                                tailleTexte: 10
                                texte: Langue.t("LOGITHÈQUE")
                                onClic: hub.ouvrirVue("logitheque")
                            }
                            Item { Layout.fillWidth: true }
                            // Bureaux : un clic y va ; « + » en ouvre un nouveau.
                            // En rétro : petites touches à LED (allumée = bureau actuel).
                            Text {
                                visible: rangBureaux.etiquetteVisible
                                text: Theme.retro ? Langue.t("BUREAUX") : Langue.t("Bureaux")
                                color: Theme.paleModule
                                font.family: Theme.policeDonnees
                                font.pixelSize: Theme.retro ? 10 : 12
                                font.letterSpacing: Theme.retro ? 1.5 : 0
                            }
                            Repeater {
                                model: (Hyprland.workspaces ? Hyprland.workspaces.values : []).filter(w => w.id > 0).sort((a, b) => a.id - b.id)
                                delegate: Item {
                                    id: caseBureau
                                    required property var modelData
                                    readonly property bool actuel: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === modelData.id
                                    // Assez large pour que la LED (en haut à gauche) ne touche pas le chiffre
                                    implicitWidth: Theme.retro ? (modBureaux.cran === 2 ? 60 : 52) : (modBureaux.cran === 2 ? 42 : 32)
                                    implicitHeight: Theme.retro ? (modBureaux.cran === 2 ? 44 : 34) : (modBureaux.cran === 2 ? 42 : 32)
                                    function aller() {
                                        hub.executer(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + modelData.id + " })"]);
                                        hub.ouvert = false;
                                    }
                                    Touche {
                                        visible: Theme.retro
                                        anchors.fill: parent
                                        arrondi: 8
                                        tailleTexte: 13
                                        texte: String(caseBureau.modelData.id)
                                        led: true
                                        allumee: caseBureau.actuel
                                        onClic: caseBureau.aller()
                                    }
                                    Rectangle {
                                        visible: !Theme.retro
                                        anchors.fill: parent
                                        radius: height / 2
                                        color: caseBureau.actuel ? Theme.accent : (zoneBureau.containsMouse ? Theme.carteChoisie : Theme.carte)
                                        border.width: 1
                                        border.color: Theme.trait
                                        Text {
                                            anchors.centerIn: parent
                                            text: caseBureau.modelData.id
                                            color: caseBureau.actuel ? Theme.surAccent : Theme.texte
                                            font.family: Theme.police
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                        }
                                        MouseArea {
                                            id: zoneBureau
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: caseBureau.aller()
                                        }
                                    }
                                }
                            }
                            Touche {
                                visible: Theme.retro
                                implicitWidth: modBureaux.cran === 2 ? 44 : 34
                                implicitHeight: modBureaux.cran === 2 ? 44 : 34
                                arrondi: 8
                                glyphe: "+"
                                tailleIcone: 20
                                onClic: {
                                    hub.executer(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = \"empty\" })"]);
                                    hub.ouvert = false;
                                }
                            }
                            Bouton {
                                visible: !Theme.retro
                                glyphe: "+"
                                rond: true
                                onClic: {
                                    hub.executer(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = \"empty\" })"]);
                                    hub.ouvert = false;
                                }
                            }
                            // Mode du bureau actuel : fenêtres en tuiles ou flottantes (Super+T)
                            Touche {
                                visible: Theme.retro
                                implicitWidth: rangBureaux.flottantCompact ? 34 : (modBureaux.cran === 2 ? 118 : 104)
                                implicitHeight: modBureaux.cran === 2 ? 44 : 34
                                arrondi: 8
                                tailleTexte: 10
                                texte: rangBureaux.flottantCompact ? "" : Langue.t("FLOTTANT")
                                trace: rangBureaux.flottantCompact ? hub.traceFlottant : ""
                                tailleIcone: 16
                                led: !rangBureaux.flottantCompact
                                allumee: hub.bureauFlottant
                                accent: rangBureaux.flottantCompact && hub.bureauFlottant
                                onClic: hub.basculerBureau()
                            }
                            Bouton {
                                visible: !Theme.retro
                                texte: rangBureaux.flottantCompact ? "" : Langue.t("Flottant")
                                glyphe: rangBureaux.flottantCompact ? "⧉" : ""
                                rond: rangBureaux.flottantCompact
                                plein: hub.bureauFlottant
                                onClic: hub.basculerBureau()
                            }
                        }
                    }
                    ModuleHub {
                        id: modFenetres
                        cle: "fenetres"
                        racine: hub
                        // Fenêtres ouvertes (masquées pendant une recherche, pour la place)
                        ModFenetres {
                            hub: soiMeme
                            mod: modFenetres
                        }
                    }
                    ModuleHub {
                        id: modCalendrier
                        cle: "calendrier"
                        racine: hub
                        ModCalendrier {
                            cran: modCalendrier.cran
                            hauteurFond: modCalendrier.hauteurCase
                            actif: hub.ouvert && modCalendrier.place
                            maintenant: hub.maintenant
                            onOuvrirVue: hub.ouvrirCalendrier()
                        }
                    }
                    ModuleHub {
                        id: modMeteo
                        cle: "meteo"
                        racine: hub
                        ModMeteo {
                            cran: modMeteo.cran
                            hauteurFond: modMeteo.hauteurCase
                            donnees: hub.meteo
                            dessin: vueMeteo
                            onOuvrirVue: hub.ouvrirVue("meteo")
                        }
                    }
                    ModuleHub {
                        id: modRadio
                        cle: "radio"
                        racine: hub
                        ModRadio {
                            cran: modRadio.cran
                            hauteurFond: modRadio.hauteurCase
                            onOuvrirVue: hub.ouvrirVue("radio")
                        }
                    }
                    ModuleHub {
                        id: modRapides
                        cle: "rapides"
                        racine: hub
                        ModRapides {
                            objectName: "contenuRapides"
                            hub: soiMeme
                            cran: modRapides.cran
                            hauteurFond: modRapides.hauteurCase
                            actif: hub.ouvert && modRapides.place
                        }
                    }
                    ModuleHub {
                        id: modDisque
                        cle: "disque"
                        racine: hub
                        ModDisque {
                            cran: modDisque.cran
                            hauteurFond: modDisque.hauteurCase
                            actif: hub.ouvert && modDisque.place
                        }
                    }
                    ModuleHub {
                        id: modNotes
                        cle: "notes"
                        racine: hub
                        contenuVivant: false
                        ModNotes {
                            cran: modNotes.cran
                            hauteurFond: modNotes.hauteurCase
                            onFinEdition: recherche.forceActiveFocus()
                        }
                    }
                    ModuleHub {
                        id: modMixeur
                        cle: "mixeur"
                        racine: hub
                        ModMixeur {
                            cran: modMixeur.cran
                            hauteurFond: modMixeur.hauteurCase
                            actif: hub.ouvert && modMixeur.place
                            onOuvrirVue: hub.ouvrirVue("mixeur")
                        }
                    }

                    ReperesGlisser {
                        hub: soiMeme
                        anchors.fill: parent
                        z: 40
                    }
                }

                TiroirEdition {
                    id: tiroirEdition
                    hub: soiMeme
                }

                // Aide clavier
                Row {
                    visible: !hub.edition
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 2
                    spacing: 16
                    Repeater {
                        model: hub.enRecherche ? [["↑ ↓", Langue.t("choisir")], ["↵", Langue.t("ouvrir")], [Langue.t("Échap"), Langue.t("quitter")]] : [["↑ ↓ ← →", Langue.t("naviguer")], ["↵", Langue.t("ouvrir")], [Langue.t("Suppr"), "fermer"], [Langue.t("Échap"), Langue.t("quitter")]]
                        delegate: Row {
                            required property var modelData
                            spacing: 6
                            Rectangle {
                                width: touche.implicitWidth + 12
                                height: 20
                                radius: 5
                                color: Theme.bouton
                                border.width: 1
                                border.color: Theme.trait
                                Text {
                                    id: touche
                                    anchors.centerIn: parent
                                    text: modelData[0]
                                    color: Theme.retro ? Theme.paleModule : Theme.discret
                                    font.family: Theme.retro ? Theme.policeEtiquette : Theme.police
                                    font.pixelSize: 11
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Theme.retro ? String(modelData[1]).toUpperCase() : modelData[1]
                                color: Theme.retro ? Theme.paleModule : Theme.discret
                                font.family: Theme.retro ? Theme.policeEtiquette : Theme.police
                                font.pixelSize: 11
                            }
                        }
                    }
                }
            }
        }

        // ===================== Vue calendrier =====================
        VueDifferee {
            id: chargeCalendrier
            racine: hub
            nom: "calendrier"
            x: 28
            y: 26
            width: parent.width - 56
            sourceComponent: Agenda {
                hauteurMax: hub.hauteurAccueil
                actif: hub.vue === "calendrier"
                onFermer: hub.echap()
            }
        }

        MenuHub {
            id: menuHub
            hub: soiMeme
        }
        // Bulle Wi-Fi / Bluetooth du module « Réglages rapides »
        BulleRapide {
            id: bulleRapide
            hub: soiMeme
        }

        Rectangle {
            id: eclair
            anchors.fill: parent
            radius: parent.radius
            color: "#ffffff"
            opacity: 0
            z: 10
        }

        // ===================== Vues de l'atelier =====================
        VueDifferee {
            id: chargeMixeur
            racine: hub
            nom: "mixeur"
            x: 28
            y: 26
            width: parent.width - 56
            sourceComponent: Mixeur {
                actif: hub.vue === "mixeur" && hub.ouvert
                onFermer: hub.echap()
            }
        }
        VueDifferee {
            id: chargeRadio
            racine: hub
            nom: "radio"
            x: 28
            y: 26
            width: parent.width - 56
            sourceComponent: RadioVue {
                actif: hub.vue === "radio" && hub.ouvert
                onFermer: hub.echap()
            }
        }
        VueDifferee {
            id: chargeCalcul
            racine: hub
            nom: "calculatrice"
            x: 28
            y: 26
            width: parent.width - 56
            sourceComponent: Calculatrice {
                actif: hub.vue === "calculatrice" && hub.ouvert
                onFermer: hub.echap()
            }
        }
        VueDifferee {
            id: chargeLogitheque
            racine: hub
            nom: "logitheque"
            x: 28
            y: 26
            width: parent.width - 56
            sourceComponent: Logitheque {
                objectName: "vueLogitheque"
                hauteur: hub.hauteurAccueil
                actif: hub.vue === "logitheque" && hub.ouvert
                onFermer: hub.echap()
            }
        }
        Meteo {
            id: vueMeteo
            x: 28
            y: 26
            width: parent.width - 56
            donnees: hub.meteo
            actif: hub.vue === "meteo" && hub.ouvert
            opacity: hub.vue === "meteo" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: Theme.duree }
            }
            onFermer: hub.echap()
            onActualiser: {
                lectureMeteo.running = false;
                lectureMeteo.command = [hub.home + "/.local/share/foyer/bin/foyer-reglages", "meteo", "forcer"];
                lectureMeteo.running = true;
            }
        }

        // ===================== Presse-papier =====================
        VueDifferee {
            id: chargePressePapier
            racine: hub
            nom: "pressepapier"
            x: 28
            y: 26
            width: parent.width - 56
            sourceComponent: PressePapier {
                hauteur: hub.hauteurAccueil
                actif: hub.vue === "pressepapier" && hub.ouvert
                onFermer: hub.echap()
                onCopie: hub.ouvert = false
            }
        }

        // ===================== Toutes les applications =====================
        VueDifferee {
            id: chargeApplications
            racine: hub
            nom: "applications"
            x: 28
            y: 26
            width: parent.width - 56
            sourceComponent: Applications {
                objectName: "vueApplications"
                height: hub.hauteurAccueil
                actif: hub.vue === "applications" && hub.ouvert
                onLancer: e => {
                    hub.lancerEntree(e);
                    hub.ouvert = false;
                }
                onFermer: {
                    hub.vue = "accueil";
                    recherche.forceActiveFocus();
                }
            }
        }

        // ===================== Vue réglages =====================
        VueDifferee {
            id: chargeReglages
            racine: hub
            nom: "reglages"
            x: 28
            y: 26
            width: parent.width - 56
            sourceComponent: Reglages {
                objectName: "vueReglages"
                height: hub.hauteurAccueil
                hauteurMax: hub.hauteurAccueil
                pastille: hub.pastille
                disposition: hub.disposition
                actif: hub.vue === "reglages" && hub.ouvert
                onFermer: {
                    hub.vue = "accueil";
                    recherche.forceActiveFocus();
                }
            }
        }
    }
}
