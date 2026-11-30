// Géré par Foyer. Le hub : un seul point d'entrée (touche Super).
// v3, d'après les maquettes validées : panneau flottant, en-tête au choix,
// recherche qui pousse le contenu (calcul, applications, tuiles, fenêtres,
// fichiers, web), tuiles aux icônes officielles, lecteur avec égaliseur,
// fenêtres par bureau (3 dispositions), calendrier qui s'ouvre depuis la date.
// Couleurs, police, arrondis : Theme.qml. Disposition : ~/.config/foyer/disposition.json.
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
    readonly property int nbTuiles: tuiles.length
    readonly property int colonnes: 7
    readonly property var fenetres: listerFenetres()
    readonly property var fenetresVisibles: segment === 0 ? fenetres : fenetres.filter(f => f.bureau === segment)
    readonly property var lecteur: lecteurActif()
    readonly property string entete: disposition.entete || "compacte"
    readonly property string modeBureaux: disposition.bureaux || "titres"
    readonly property bool afficherMusique: !disposition.widgets || disposition.widgets.musique !== false
    readonly property bool afficherFenetres: !disposition.widgets || disposition.widgets.fenetres !== false
    readonly property bool egaliseur: (disposition.visualiseur || "colonnes") === "colonnes"
    readonly property int nbBarres: Theme.eco ? 12 : 24
    // Thème Atelier : instruments (vumètres) et touches de l'atelier
    readonly property bool afficherInstruments: Theme.retro && (!disposition.widgets || disposition.widgets.instruments !== false)
    property var sondes: ({ cpu: 0, gpu: 0, mem: 0, temp: null, tempGpu: null, memUtilisee: 0, memTotale: 1 })
    property var meteo: null
    property alias defilement: defileur.contentY
    property alias texteRecherche: recherche.text
    property alias catalogueLogitheque: vueLogitheque.catalogue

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
        if (ouvert) {
            Sons.jouer("ouverture");
            if (Theme.retro && Theme.animations && !Theme.eco)
                allumage.restart();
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
        path: hub.home + "/.config/foyer/disposition.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                hub.disposition = JSON.parse(text());
            } catch (e) {
                console.warn("disposition.json illisible : " + e);
                hub.disposition = {};
            }
        }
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
        if (visible && Theme.retro && Date.now() - lectureMeteo.derniere > 30 * 60000) {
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
        command: ["cava", "-p", hub.home + "/.config/foyer/cava.conf"]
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
                res.push({ genre: "caractere", groupe: "Emojis et caractères · Entrée pour insérer", nom: c.nom, detail: "", icone: c.car, valeur: c.car });
            return res;
        }
        const calcul = calculer(brut);
        if (calcul !== null)
            res.push({ genre: "calcul", groupe: "Calcul", nom: brut.replace(/\*/g, " × ") + " = " + String(calcul).replace(".", ","), detail: "Entrée pour copier", icone: "", valeur: String(calcul) });

        // Réglages : « wifi », « son », « thème »… ouvrent directement la bonne rubrique.
        const motsReglages = [
            ["accueil", "Réglages", "reglages parametres preferences configuration options"],
            ["wifi", "Wi-Fi", "wifi wi-fi reseau internet connexion sans fil"],
            ["bluetooth", "Bluetooth", "bluetooth casque ecouteurs souris sans fil appairer"],
            ["son", "Son", "sons systeme clic son volume audio haut-parleurs micro micros sortie casque"],
            ["ecrans", "Écrans", "ecran ecrans luminosite affichage echelle videoprojecteur projecteur recopie resolution nocturne nuit lumiere bleue orientation"],
            ["energie", "Énergie", "energie batterie veille verrouillage capot charge economie"],
            ["wifi", "Mode avion", "avion mode avion"],
            ["entrees", "Souris et clavier", "souris clavier pave tactile touchpad pointeur defilement disposition azerty qwerty bepo"],
            ["notifications", "Notifications", "notifications ne pas deranger alertes"],
            ["theme", "Thème", "theme couleur couleurs accent transparence arrondi apparence"],
            ["accessibilite", "Accessibilité", "accessibilite taille texte police grand animations contraste"],
            ["confidentialite", "Confidentialité", "confidentialite vie privee fichiers recents corbeille presse-papier"],
            ["applications", "Applications", "applications par defaut navigateur courriel pdf ouvrir avec demarrage automatique"],
            ["agendas", "Agendas", "agenda agendas calendrier pronote caldav ical"],
            ["imprimantes", "Imprimantes", "imprimante imprimer scanner numeriser scan cups"],
            ["systeme", "Système", "systeme mise a jour version disque stockage a propos imprimante heure date instantane instantanes btrfs sauvegarde snapper restaurer"],
            ["compte", "Compte", "compte photo nom mot de passe utilisateur fond d'ecran avatar"],
            ["personnaliser", "Personnaliser le hub", "personnaliser disposition hub en-tete egaliseur blocs"],
            ["applications-toutes", "Toutes les applications", "toutes applications programmes logiciels liste"],
            ["logitheque", "Logithèque", "logitheque installer installation logiciel application telecharger store magasin flathub aur jeux steam appimage"]
        ];
        let nbReglages = 0;
        for (const m of motsReglages) {
            if (nbReglages < 2 && (normaliser(m[1]).startsWith(q) || m[2].split(" ").some(w => q.length >= 3 && w.startsWith(q))))
                res.push({ genre: "reglage", groupe: "Réglages", nom: m[1], detail: m[0] === "accueil" ? "Tous les réglages" : (m[0] === "personnaliser" ? "Disposition du hub" : "Réglages › " + m[1]), icone: "", trace: vueReglages.icones[({ personnaliser: "theme", "applications-toutes": "applications", logitheque: "applications" })[m[0]] || m[0]] || vueReglages.icones.systeme, valeur: m[0] }), nbReglages++;
        }

        // Actions rapides : rester éveillé, enregistrer l'écran, projecteur, mise à jour…
        const p = hub.pastille;
        const actions = [
            ["eveille", p && p.eveille ? "Ne plus rester éveillé" : "Rester éveillé", "☕", "rester eveille veille caffeine empecher ecran allume reveil", p && p.eveille ? "Actif : la veille est bloquée" : "Bloque la mise en veille"],
            ["capture", "Capture d'écran", "▣", "capture ecran impression impr screenshot copie image", "Impr. écran"],
            ["enregistrer", p && p.enregistre ? "Arrêter l'enregistrement" : "Enregistrer l'écran", "⏺", "enregistrer enregistrement video ecran filmer capture tutoriel", "Super + Alt + R"],
            ["enregistrer-zone", "Enregistrer une zone de l'écran", "⬚", "enregistrer enregistrement video zone partie filmer", "Super + Alt + Maj + R"],
            ["projection", "Affichage du projecteur", "⧉", "projecteur videoprojecteur dupliquer etendre recopie affichage presentation second ecran", "Super + P"],
            ["maj", p && p.majDispo > 0 ? "Mettre à jour (" + p.majDispo + ")" : "Mettre à jour", "⟳", "mise a jour mettre a jour maj update upgrade", "Lance « foyer update » dans un terminal"],
            ["caracteres", "Emojis et caractères spéciaux", "☺", "emoji emojis smiley caractere caracteres speciaux symbole accent majuscule", "Super + ; ou « : » dans la recherche"]
        ];
        for (const a of actions) {
            if (normaliser(a[1]).startsWith(q) || a[3].split(" ").some(w => q.length >= 3 && w.startsWith(q)))
                res.push({ genre: "action", groupe: "Actions", nom: a[1], detail: a[4], icone: a[2], valeur: a[0] });
        }
        // Caractères spéciaux sur un mot exact ou presque (« oe », « euro », « guillemets »)
        if (q.length >= 2 && res.length < 6) {
            for (const c of Caracteres.chercher(q, normaliser, false, 3))
                res.push({ genre: "caractere", groupe: "Caractères", nom: c.nom, detail: "Entrée pour insérer", icone: c.car, valeur: c.car });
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
                apps.push({ genre: "app", groupe: "Applications", nom: a.name, detail: a.genericName || a.comment || "", icone: a.icon || "", donnee: a, score: score });
        }
        apps.sort((x, y) => x.score - y.score || x.nom.localeCompare(y.nom));
        res.push(...apps.slice(0, 4));

        const tuilesTrouvees = hub.tuiles.filter(t => normaliser(t.nom).includes(q) || normaliser(t.description).includes(q)).slice(0, 3);
        for (const t of tuilesTrouvees)
            res.push({ genre: "tuile", groupe: "Tuiles", nom: t.nom, detail: t.description || "", icone: iconeTuile(t), donnee: t });

        const fen = hub.fenetres.filter(f => normaliser(f.fenetre.title).includes(q) || normaliser(f.fenetre.appId).includes(q)).slice(0, 3);
        for (const f of fen) {
            const e = DesktopEntries.heuristicLookup(f.fenetre.appId);
            res.push({ genre: "fenetre", groupe: "Fenêtres ouvertes", nom: f.fenetre.title || f.fenetre.appId, detail: f.bureau > 0 ? "Bureau " + f.bureau : "", icone: e ? e.icon : f.fenetre.appId, donnee: f.fenetre });
        }

        for (const chemin of hub.fichiers) {
            const morceaux = chemin.split("/");
            res.push({ genre: "fichier", groupe: "Fichiers", nom: morceaux[morceaux.length - 1], detail: chemin.replace(hub.home, "~").split("/").slice(0, -1).join("/"), icone: "text-x-generic", valeur: chemin });
        }

        for (const c of hub.contenus) {
            if (hub.fichiers.includes(c.chemin))
                continue;
            res.push({ genre: "fichier", groupe: "Dans les documents", nom: c.nom, extrait: c.extrait, detail: c.chemin.replace(hub.home, "~").split("/").slice(0, -1).join("/"), icone: "text-x-generic", valeur: c.chemin });
        }

        res.push({ genre: "web", groupe: "Web", nom: "Rechercher « " + brut + " » sur le web", detail: "DuckDuckGo", icone: "", valeur: "https://duckduckgo.com/?q=" + encodeURIComponent(brut) });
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
            return "Bureau " + b + (actuel ? " · actuel" : "");
        }
        return b < 0 ? (hub.fenetres.some(f => f.bureau === b && f.reduite) ? "Fenêtres réduites" : "Bureau spécial") : "Fenêtres ouvertes";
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
    function bas() {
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

    function lateral(sens) {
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
        if (enRecherche || curseur < nbTuiles)
            return false;
        const f = fenetresVisibles[curseur - nbTuiles];
        if (f)
            f.fenetre.close();
        return true;
    }

    function echap() {
        if (["applications", "mixeur", "radio", "calculatrice", "meteo", "logitheque"].includes(vue)) {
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
        if (icone.startsWith("/")) return "file://" + icone;
        // Chaîne vide si l'icône n'existe pas : la tuile affiche alors l'initiale.
        return Quickshell.iconPath(icone, true);
    }

    function iconeTuile(t) {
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
        const v = ({ mixeur: vueMixeur, radio: vueRadio, calculatrice: vueCalcul, meteo: vueMeteo, logitheque: vueLogitheque })[nom];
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
        width: Math.min(Theme.retro ? 760 : 720, hub.width - 48)
        // Vues compactes (mixeur, radio, calculatrice, météo) : le panneau prend
        // leur hauteur, sans grand vide en dessous.
        readonly property var vueCompacte: ({ mixeur: vueMixeur, radio: vueRadio, calculatrice: vueCalcul, meteo: vueMeteo })[hub.vue] || null
        height: Math.min((hub.vue === "accueil" ? vueAccueil.implicitHeight : (vueCompacte ? Math.min(vueCompacte.implicitHeight + 10, hub.hauteurAccueil) : hub.hauteurAccueil)) + 52, hub.height - y - 16)
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(24, Math.min(48, hub.height * 0.05))
        radius: Theme.arrondiPanneau
        color: Theme.panneau
        border.width: 1
        border.color: Theme.retro ? Theme.toucheBord : Theme.trait
        clip: true
        transform: Scale {
            id: echelle
            origin.x: panneau.width / 2
            origin.y: panneau.height / 2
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
        }

        // Vue d'accueil dans une zone qui défile si l'écran est trop petit
        // (portable 1366×768 avec beaucoup de fenêtres ouvertes).
        Flickable {
            id: defileur
            objectName: "defileur"
            anchors.fill: parent
            contentHeight: vueAccueil.implicitHeight + 52
            interactive: hub.vue === "accueil" && contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            visible: vueAccueil.opacity > 0

            // ===================== Vue d'accueil =====================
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

                // En-tête « atelier » : marque et LED, grande heure en chiffres, date
                // cliquable (calendrier) et batterie en segments.
                RowLayout {
                    visible: Theme.retro
                    Layout.fillWidth: true
                    spacing: 16
                    ColumnLayout {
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
                            text: "BUREAU " + (Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1)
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
                        font.pixelSize: 60
                        font.weight: Font.Medium
                        font.letterSpacing: -3
                    }
                    ColumnLayout {
                        spacing: 6
                        Layout.alignment: Qt.AlignBottom
                        Layout.bottomMargin: 6
                        Layout.minimumWidth: 120
                        Text {
                            Layout.alignment: Qt.AlignRight
                            text: Qt.locale("fr_FR").toString(hub.maintenant, "ddd d MMM").replace(/\./g, "").toUpperCase()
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
                }

                // En-tête « compacte » : petite heure, date cliquable, batterie
                RowLayout {
                    visible: !Theme.retro && hub.entete === "compacte"
                    Layout.fillWidth: true
                    spacing: 14
                    Text {
                        text: Qt.formatDateTime(hub.maintenant, "HH:mm")
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 34
                        font.weight: Font.Bold
                        font.letterSpacing: -1.2
                    }
                    DateCliquable {
                        Layout.fillWidth: true
                        date: hub.maintenant
                        onClic: hub.ouvrirCalendrier()
                    }
                    Batterie {}
                }

                // En-tête « ligne » : date à gauche, heure au centre, batterie à droite
                Item {
                    visible: !Theme.retro && hub.entete === "ligne"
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
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 6
                    }
                }

                // En-tête « centrée » : grande heure, date et batterie dessous
                ColumnLayout {
                    visible: !Theme.retro && hub.entete === "centree"
                    Layout.fillWidth: true
                    spacing: 4
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.formatDateTime(hub.maintenant, "HH") + "<font color='" + Theme.accent + "'>:</font>" + Qt.formatDateTime(hub.maintenant, "mm")
                        textFormat: Text.StyledText
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 80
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

                // Barre de recherche
                TextField {
                    id: recherche
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.retro ? 48 : 58
                    placeholderText: Theme.retro ? "CHERCHER — APPLI, RÉGLAGE, CALCUL, « : » POUR LES EMOJIS" : "Rechercher"
                    placeholderTextColor: Theme.discret
                    color: Theme.texte
                    font.family: Theme.retro ? Theme.policeMono : Theme.police
                    font.pixelSize: Theme.retro ? 15 : 21
                    font.letterSpacing: Theme.retro ? 0.5 : 0
                    leftPadding: Theme.retro ? 40 : 52
                    background: Rectangle {
                        radius: Theme.retro ? 12 : 18
                        color: Theme.retro ? Theme.creux : Theme.carte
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
                            color: Theme.retro ? Theme.accent : Theme.discret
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
                    Keys.onLeftPressed: event => event.accepted = hub.lateral(-1)
                    Keys.onRightPressed: event => event.accepted = hub.lateral(1)
                    Keys.onDeletePressed: event => event.accepted = hub.fermerChoix()
                    Keys.onReturnPressed: hub.valider()
                    Keys.onEnterPressed: hub.valider()
                }

                // Résultats : la zone s'ouvre et pousse le reste vers le bas
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: hub.enRecherche ? listeResultats.implicitHeight : 0
                    Layout.topMargin: hub.enRecherche ? 0 : -18
                    clip: true
                    opacity: hub.enRecherche ? 1 : 0
                    Behavior on Layout.preferredHeight {
                        NumberAnimation {
                            duration: Theme.duree
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on Layout.topMargin {
                        NumberAnimation { duration: Theme.duree }
                    }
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
                                                text: res.modelData.nom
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
                                            text: res.modelData.detail
                                            color: Theme.discret
                                            font.family: Theme.police
                                            font.pixelSize: 12
                                            elide: Text.ElideMiddle
                                            Layout.maximumWidth: 260
                                        }
                                    }
                                    MouseArea {
                                        id: zoneRes
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: hub.activer(res.modelData)
                                    }
                                }
                            }
                        }
                    }
                }

                // Le reste du hub : atténué pendant une recherche
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 18
                    opacity: hub.enRecherche ? 0.45 : 1
                    Behavior on opacity {
                        NumberAnimation { duration: Theme.duree }
                    }

                    // Tuiles en touches (thème Atelier) : la LED s'allume quand
                    // l'application a une fenêtre ouverte.
                    GridLayout {
                        id: grilleRetro
                        visible: Theme.retro && hub.tuiles.length > 0
                        Layout.fillWidth: true
                        readonly property real case_: (width - 10 * (hub.colonnes - 1)) / hub.colonnes
                        columns: hub.colonnes
                        columnSpacing: 10
                        rowSpacing: 10
                        Repeater {
                            model: hub.tuiles
                            delegate: ColumnLayout {
                                id: touchetuile
                                required property var modelData
                                required property int index
                                readonly property string icone: hub.iconeTuile(modelData)
                                readonly property string cible: ((modelData.action || {}).cible || "").toLowerCase()
                                readonly property bool ouverte: (modelData.action || {}).type === "app" && hub.fenetres.some(f => {
                                    const id = (f.fenetre.appId || "").toLowerCase();
                                    return id !== "" && (id === touchetuile.cible || touchetuile.cible.endsWith(id) || id.endsWith(touchetuile.cible));
                                })
                                Layout.preferredWidth: grilleRetro.case_
                                Layout.maximumWidth: grilleRetro.case_
                                spacing: 7
                                Touche {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 72
                                    initiale: (touchetuile.modelData.nom || "?").charAt(0).toUpperCase()
                                    arrondi: 14
                                    led: true
                                    allumee: touchetuile.ouverte
                                    choisie: hub.curseur === touchetuile.index
                                    sombre: (touchetuile.modelData.action || {}).type === "commande"
                                    image: hub.estGlyphe(touchetuile.icone) ? "" : hub.chemin(touchetuile.icone)
                                    glyphe: hub.estGlyphe(touchetuile.icone) ? touchetuile.icone : ""
                                    tailleIcone: 30
                                    onClic: {
                                        hub.lancerTuile(touchetuile.modelData);
                                        hub.ouvert = false;
                                    }
                                }
                                Text {
                                    Layout.preferredWidth: grilleRetro.case_
                                    horizontalAlignment: Text.AlignHCenter
                                    text: (touchetuile.modelData.nom || "").toUpperCase()
                                    color: Theme.etiquette
                                    font.family: Theme.policeMono
                                    font.pixelSize: 10
                                    font.letterSpacing: 0.5
                                    // Deux lignes au plus : « METTRE À JOUR » ne se coupe plus
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    lineHeight: 0.95
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    // Tuiles
                    GridLayout {
                        visible: !Theme.retro && hub.tuiles.length > 0
                        Layout.fillWidth: true
                        columns: hub.colonnes
                        columnSpacing: 8
                        rowSpacing: 8

                        Repeater {
                            model: hub.tuiles
                            delegate: Rectangle {
                                id: tuile
                                required property var modelData
                                required property int index
                                readonly property bool choisie: hub.curseur === index
                                readonly property string icone: hub.iconeTuile(modelData)
                                Layout.fillWidth: true
                                Layout.preferredHeight: 96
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
                                        width: 44
                                        height: 44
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
                                            sourceSize.width: 44
                                            sourceSize.height: 44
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
                                        width: tuile.width - 10
                                        horizontalAlignment: Text.AlignHCenter
                                        text: tuile.modelData.nom || ""
                                        color: Theme.texte
                                        font.family: Theme.police
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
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
                            }
                        }
                    }

                    // Lecteur de musique + égaliseur
                    Rectangle {
                        id: musique
                        readonly property var p: hub.lecteur
                        visible: !Theme.retro && hub.afficherMusique && p !== null
                        Layout.fillWidth: true
                        Layout.preferredHeight: hub.egaliseur ? 128 : 74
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
                                Rectangle {
                                    Layout.preferredWidth: 48
                                    Layout.preferredHeight: 48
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
                                    Text {
                                        text: musique.p ? (musique.p.trackTitle || musique.p.identity || "Lecture") : ""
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
                                    glyphe: "⏭"
                                    actif: !!(musique.p && musique.p.canGoNext)
                                    onClic: musique.p.next()
                                }
                            }

                            // Égaliseur en colonnes (cava) ; à plat si rien ne joue
                            Row {
                                visible: hub.egaliseur
                                Layout.fillWidth: true
                                Layout.preferredHeight: 44
                                spacing: 4
                                Repeater {
                                    model: hub.nbBarres
                                    delegate: Item {
                                        id: colonne
                                        required property int index
                                        readonly property real niveau: hub.barres.length > index ? hub.barres[index] : 0
                                        width: (parent.width - (hub.nbBarres - 1) * 4) / hub.nbBarres
                                        height: 44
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
                        visible: Theme.retro && hub.afficherMusique && hub.lecteur !== null
                        Layout.fillWidth: true
                        lecteur: hub.lecteur
                        actif: hub.ouvert && hub.vue === "accueil"
                    }

                    // Instruments (thème Atelier) : vumètres, mémoire, touches de l'atelier
                    RowLayout {
                        visible: hub.afficherInstruments && !hub.enRecherche
                        Layout.fillWidth: true
                        spacing: 12
                        Repeater {
                            model: [
                                { nom: "CPU", valeur: hub.sondes.cpu, detail: hub.sondes.temp !== null && hub.sondes.temp !== undefined ? hub.sondes.temp + " °C" : "" },
                                { nom: "GPU", valeur: hub.sondes.gpu, detail: hub.sondes.tempGpu !== null && hub.sondes.tempGpu !== undefined ? hub.sondes.tempGpu + " °C" : "" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: vuInstr.implicitHeight + 20
                                radius: 16
                                color: Theme.module
                                border.width: 1
                                border.color: Theme.moduleBord
                                Vumetre {
                                    id: vuInstr
                                    x: 10
                                    y: 10
                                    width: parent.width - 20
                                    nom: parent.modelData.nom
                                    valeur: parent.modelData.valeur
                                    detail: parent.modelData.detail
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
                            Layout.preferredWidth: 132
                            Layout.fillHeight: true
                            radius: 16
                            color: Theme.module
                            border.width: 1
                            border.color: Theme.moduleBord
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 8
                                Text {
                                    text: "MÉMOIRE"
                                    color: Theme.etiquette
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
                                    text: (hub.sondes.memUtilisee / 1073741824).toFixed(1).replace(".", ",") + " / " + Math.round(hub.sondes.memTotale / 1073741824) + " Go"
                                    color: Theme.encre
                                    font.family: Theme.policeMono
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                }
                            }
                        }
                    }
                    RowLayout {
                        visible: Theme.retro && !hub.enRecherche
                        Layout.fillWidth: true
                        spacing: 10
                        Touche {
                            Layout.preferredWidth: 1
                            Layout.fillWidth: true
                            implicitHeight: 40
                            texte: "MIXEUR"
                            trace: "M5 4v16M12 4v16M19 4v16M3 15h4M10 8h4M17 13h4"
                            tailleIcone: 14
                            tailleTexte: 10
                            onClic: hub.ouvrirVue("mixeur")
                        }
                        Touche {
                            Layout.preferredWidth: 1
                            Layout.fillWidth: true
                            implicitHeight: 40
                            texte: "RADIO"
                            trace: "M4 9h16v11H4zM7 9l9-5M8 14.5a1.5 1.5 0 1 0 0.01 0M13 13h4M13 16h4"
                            tailleIcone: 14
                            tailleTexte: 10
                            led: true
                            allumee: Radio.enEcoute
                            onClic: hub.ouvrirVue("radio")
                        }
                        Touche {
                            Layout.preferredWidth: 1
                            Layout.fillWidth: true
                            implicitHeight: 40
                            texte: "CALCUL"
                            trace: "M6 3h12v18H6zM9 7h6M9 12h.01M12 12h.01M15 12h.01M9 16h.01M12 16h.01M15 16h.01"
                            tailleIcone: 14
                            tailleTexte: 10
                            onClic: hub.ouvrirVue("calculatrice")
                        }
                        Touche {
                            Layout.preferredWidth: 1
                            Layout.fillWidth: true
                            implicitHeight: 40
                            texte: hub.meteo ? "MÉTÉO " + Math.round(hub.meteo.actuel.temperature) + "°" : "MÉTÉO"
                            trace: "M7 18h10a4 4 0 0 0 0-8 6 6 0 0 0-11.5 2A3 3 0 0 0 7 18z"
                            tailleIcone: 14
                            tailleTexte: 10
                            onClic: hub.ouvrirVue("meteo")
                        }
                        // Envoi de fichiers entre appareils (LocalSend)
                        Touche {
                            Layout.preferredWidth: 1
                            Layout.fillWidth: true
                            implicitHeight: 40
                            texte: "ENVOI"
                            trace: "M4 12l16-8-6 16-3-7zM11 13l9-9"
                            tailleIcone: 14
                            tailleTexte: 10
                            onClic: {
                                hub.ouvert = false;
                                Quickshell.execDetached(["uwsm", "app", "--", "flatpak", "run", "org.localsend.localsend_app"]);
                            }
                        }
                        Touche {
                            Layout.preferredWidth: 1
                            Layout.fillWidth: true
                            implicitHeight: 40
                            texte: "FENÊTRES"
                            trace: "M3 4h8v7H3zM13 4h8v7h-8zM3 13h8v7H3zM13 13h8v7h-8z"
                            tailleIcone: 14
                            tailleTexte: 10
                            onClic: Quickshell.execDetached(["qs", "-c", "foyer", "ipc", "call", "systeme", "fenetres"])
                        }
                        // Logithèque : installer des applications
                        Touche {
                            Layout.preferredWidth: 1
                            Layout.fillWidth: true
                            implicitHeight: 40
                            texte: "APPLIS"
                            trace: "M4 7h16l-1.5 12h-13zM9 7V5a3 3 0 0 1 6 0v2"
                            tailleIcone: 14
                            tailleTexte: 10
                            onClic: hub.ouvrirVue("logitheque")
                        }
                    }

                    // Raccourcis : toutes les applications, nouveau bureau
                    RowLayout {
                        visible: !hub.enRecherche
                        Layout.fillWidth: true
                        spacing: 8
                        Bouton {
                            texte: "Toutes les applications"
                            onClic: hub.ouvrirApplications()
                        }
                        Bouton {
                            texte: "Logithèque"
                            onClic: hub.ouvrirVue("logitheque")
                        }
                        Item { Layout.fillWidth: true }
                        // Bureaux : un clic y va ; « + » en ouvre un nouveau.
                        // En rétro : petites touches à LED (allumée = bureau actuel).
                        Text {
                            text: Theme.retro ? "BUREAUX" : "Bureaux"
                            color: Theme.retro ? Theme.etiquette : Theme.discret
                            font.family: Theme.retro ? Theme.policeMono : Theme.police
                            font.pixelSize: Theme.retro ? 10 : 12
                            font.letterSpacing: Theme.retro ? 1.5 : 0
                        }
                        Repeater {
                            model: (Hyprland.workspaces ? Hyprland.workspaces.values : []).filter(w => w.id > 0).sort((a, b) => a.id - b.id)
                            delegate: Item {
                                id: caseBureau
                                required property var modelData
                                readonly property bool actuel: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === modelData.id
                                implicitWidth: Theme.retro ? 44 : 32
                                implicitHeight: Theme.retro ? 34 : 32
                                function aller() {
                                    hub.executer(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + modelData.id + " })"]);
                                    hub.ouvert = false;
                                }
                                Touche {
                                    visible: Theme.retro
                                    anchors.fill: parent
                                    arrondi: 8
                                    tailleTexte: 12
                                    texte: String(caseBureau.modelData.id)
                                    led: true
                                    allumee: caseBureau.actuel
                                    onClic: caseBureau.aller()
                                }
                                Rectangle {
                                    visible: !Theme.retro
                                    anchors.fill: parent
                                    radius: 16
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
                            implicitWidth: 34
                            implicitHeight: 34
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
                    }

                    // Fenêtres ouvertes (masquées pendant une recherche, pour la place)
                    ColumnLayout {
                        visible: hub.afficherFenetres && !hub.enRecherche
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            visible: hub.fenetres.length === 0
                            text: "Aucune fenêtre ouverte"
                            color: Theme.discret
                            font.family: Theme.police
                            font.pixelSize: 13
                            Layout.leftMargin: 6
                        }

                        // Disposition « segments » : un sélecteur filtre par bureau
                        Rectangle {
                            visible: hub.modeBureaux === "segments" && hub.fenetres.length > 0
                            Layout.preferredHeight: 34
                            Layout.preferredWidth: rangSegments.implicitWidth + 6
                            radius: 10
                            color: Theme.bouton
                            Row {
                                id: rangSegments
                                anchors.centerIn: parent
                                spacing: 2
                                Repeater {
                                    model: [0].concat(hub.bureauxOuverts())
                                    delegate: Rectangle {
                                        required property var modelData
                                        width: etiquetteSeg.implicitWidth + 26
                                        height: 28
                                        radius: 8
                                        color: hub.segment === modelData ? Theme.voile(0.18) : "transparent"
                                        Text {
                                            id: etiquetteSeg
                                            anchors.centerIn: parent
                                            text: parent.modelData === 0 ? "Tous" : "Bureau " + parent.modelData
                                            color: Theme.texte
                                            font.family: Theme.police
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: hub.segment = parent.modelData
                                        }
                                    }
                                }
                            }
                        }

                        Repeater {
                            model: hub.fenetresVisibles
                            delegate: ColumnLayout {
                                id: ligne
                                required property var modelData
                                required property int index
                                readonly property var fenetre: modelData.fenetre
                                readonly property var entree: DesktopEntries.heuristicLookup(fenetre.appId)
                                readonly property bool choisie: hub.curseur === hub.nbTuiles + index
                                readonly property bool nouveauBureau: index === 0 || hub.fenetresVisibles[index - 1].bureau !== modelData.bureau
                                Layout.fillWidth: true
                                spacing: 4

                                Text {
                                    visible: hub.modeBureaux === "titres" && ligne.nouveauBureau
                                    text: hub.nomBureau(ligne.modelData.bureau)
                                    color: Theme.discret
                                    font.family: Theme.police
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    Layout.leftMargin: 6
                                    Layout.topMargin: ligne.index === 0 ? 0 : 8
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 44
                                    radius: Theme.arrondiLigne
                                    color: ligne.choisie ? Theme.carteChoisie : (zoneFenetre.containsMouse ? Theme.carte : "transparent")
                                    border.width: ligne.choisie ? 2 : 0
                                    border.color: Theme.accent

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: hub.modeBureaux === "badges" ? 6 : 10
                                        anchors.rightMargin: 6
                                        spacing: 12
                                        Rectangle {
                                            visible: hub.modeBureaux === "badges"
                                            Layout.preferredWidth: 30
                                            Layout.preferredHeight: 30
                                            radius: 9
                                            readonly property bool actuel: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === ligne.modelData.bureau
                                            color: actuel ? Theme.accent : Theme.bouton
                                            Text {
                                                anchors.centerIn: parent
                                                text: ligne.modelData.bureau > 0 ? ligne.modelData.bureau : "·"
                                                color: parent.actuel ? Theme.surAccent : Theme.discret
                                                font.family: Theme.police
                                                font.pixelSize: 13
                                                font.weight: Font.Bold
                                            }
                                        }
                                        Image {
                                            Layout.preferredWidth: 24
                                            Layout.preferredHeight: 24
                                            source: hub.chemin(ligne.entree ? ligne.entree.icon : ligne.fenetre.appId)
                                            sourceSize.width: 24
                                            sourceSize.height: 24
                                        }
                                        Text {
                                            text: ligne.fenetre.title || ligne.fenetre.appId
                                            color: ligne.fenetre.activated ? Theme.texte : Theme.discret
                                            font.family: Theme.police
                                            font.pixelSize: 14
                                            font.weight: Font.Medium
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                        Bouton {
                                            glyphe: "✕"
                                            rond: true
                                            survol: "#5a2a24"
                                            z: 2
                                            onClic: ligne.fenetre.close()
                                        }
                                    }
                                    MouseArea {
                                        id: zoneFenetre
                                        anchors.fill: parent
                                        anchors.rightMargin: 44
                                        hoverEnabled: true
                                        onClicked: {
                                            hub.montrerFenetre(ligne.fenetre);
                                            hub.ouvert = false;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Aide clavier
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 2
                    spacing: 16
                    Repeater {
                        model: hub.enRecherche ? [["↑ ↓", "choisir"], ["↵", "ouvrir"], ["Échap", "quitter"]] : [["↑ ↓ ← →", "naviguer"], ["↵", "ouvrir"], ["Suppr", "fermer"], ["Échap", "quitter"]]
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
                                    color: Theme.discret
                                    font.family: Theme.police
                                    font.pixelSize: 11
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData[1]
                                color: Theme.discret
                                font.family: Theme.police
                                font.pixelSize: 11
                            }
                        }
                    }
                }
            }
        }

        // ===================== Vue calendrier =====================
        Agenda {
            id: vueCalendrier
            x: 28
            y: 26
            width: parent.width - 56
            hauteurMax: hub.hauteurAccueil
            actif: hub.vue === "calendrier"
            opacity: actif ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: Theme.duree }
            }
            onFermer: hub.echap()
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
        Mixeur {
            id: vueMixeur
            x: 28
            y: 26
            width: parent.width - 56
            actif: hub.vue === "mixeur" && hub.ouvert
            opacity: hub.vue === "mixeur" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: Theme.duree }
            }
            onFermer: hub.echap()
        }
        RadioVue {
            id: vueRadio
            x: 28
            y: 26
            width: parent.width - 56
            actif: hub.vue === "radio" && hub.ouvert
            opacity: hub.vue === "radio" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: Theme.duree }
            }
            onFermer: hub.echap()
        }
        Calculatrice {
            id: vueCalcul
            x: 28
            y: 26
            width: parent.width - 56
            actif: hub.vue === "calculatrice" && hub.ouvert
            opacity: hub.vue === "calculatrice" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: Theme.duree }
            }
            onFermer: hub.echap()
        }
        Logitheque {
            id: vueLogitheque
            objectName: "vueLogitheque"
            x: 28
            y: 26
            width: parent.width - 56
            hauteur: hub.hauteurAccueil
            actif: hub.vue === "logitheque" && hub.ouvert
            opacity: hub.vue === "logitheque" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: Theme.duree }
            }
            onFermer: hub.echap()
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

        // ===================== Toutes les applications =====================
        Applications {
            id: vueApplications
            objectName: "vueApplications"
            x: 28
            y: 26
            width: parent.width - 56
            height: hub.hauteurAccueil
            actif: hub.vue === "applications" && hub.ouvert
            opacity: hub.vue === "applications" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: Theme.duree }
            }
            onLancer: e => {
                hub.lancerEntree(e);
                hub.ouvert = false;
            }
            onFermer: {
                hub.vue = "accueil";
                recherche.forceActiveFocus();
            }
        }

        // ===================== Vue réglages =====================
        Reglages {
            id: vueReglages
            objectName: "vueReglages"
            x: 28
            y: 26
            width: parent.width - 56
            height: hub.hauteurAccueil
            hauteurMax: hub.hauteurAccueil
            pastille: hub.pastille
            disposition: hub.disposition
            actif: hub.vue === "reglages" && hub.ouvert
            opacity: hub.vue === "reglages" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: Theme.duree }
            }
            onFermer: {
                hub.vue = "accueil";
                recherche.forceActiveFocus();
            }
        }
    }
}
