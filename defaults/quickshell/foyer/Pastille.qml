// Géré par Foyer. La pastille, en bas au centre : notifications (elle remplace
// mako), historique, témoins micro / caméra / partage d'écran, et affichages
// système (volume, luminosité, batterie faible). Tout naît de la même pilule,
// avec la même animation : elle s'étire, montre l'information, se replie.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

PanelWindow {
    id: pastille
    // Pour les morceaux (PilulePastille, HistoriquePastille) : « pastille: pastille » viserait leur propre propriété
    readonly property var soi: pastille
    readonly property Item laPilule: pilule

    property bool historique: false
    property bool nePasDeranger: false
    // Ne pas déranger pour une durée : fin en ms (0 = sans limite), et le choix
    // fait (60 : 1 h, -1 : demain 8 h, 0 : sans limite) pour l'afficher.
    property double finSilence: 0
    property int choixSilence: 0
    onNePasDerangerChanged: if (!nePasDeranger) { finSilence = 0; choixSilence = 0; }
    function silencePour(minutes) {
        choixSilence = minutes;
        if (minutes > 0) {
            finSilence = Date.now() + minutes * 60000;
        } else if (minutes < 0) {
            const d = new Date();
            d.setDate(d.getDate() + (d.getHours() >= 8 ? 1 : 0));
            d.setHours(8, 0, 0, 0);
            finSilence = d.getTime();
        } else {
            finSilence = 0;
        }
        nePasDeranger = true;
    }
    Timer {
        interval: 30000
        repeat: true
        running: pastille.nePasDeranger && pastille.finSilence > 0
        onTriggered: if (Date.now() >= pastille.finSilence) pastille.nePasDeranger = false
    }
    property string mode: ""            // "" | notif | volume | luminosite | batterie | projection | outils
    property var projecteur: null       // Projecteur.qml : écran noir, image figée, loupe
    readonly property string etatProjecteur: projecteur ? projecteur.etat : ""
    property var notifCourante: null
    // Non lues : arrivées depuis la dernière ouverture de l'historique ET encore là.
    // Une notification retirée par son appli (lue sur le téléphone, page fermée) ou
    // déjà ouverte d'un clic ne compte plus : sinon « 1 » menait à une liste vide.
    property var nonVues: ({})
    readonly property int nonLues: (notifications || []).filter(n => n && nonVues[n.id]).length
    property int niveauLum: 0
    property var arrivees: ({})
    property bool serveurPret: false
    property bool osdPret: false
    readonly property string reglages: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-reglages"

    anchors.bottom: true
    implicitWidth: 560
    implicitHeight: 600
    color: "transparent"
    WlrLayershell.namespace: "foyer-pastille"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: historique || deplie ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    // Seule la pilule (et l'historique ouvert) reçoit la souris : le reste de la
    // fenêtre est transparent aux clics.
    mask: Region {
        item: zone
    }
    // Historique ouvert : un clic n'importe où ailleurs le referme.
    HyprlandFocusGrab {
        windows: [pastille]
        active: pastille.historique
        onCleared: pastille.historique = false
    }

    // --- Démarrage : mako s'arrête, la pastille prend les notifications --------
    Component.onCompleted: Quickshell.execDetached(["pkill", "-x", "mako"])
    Timer {
        interval: 900
        running: true
        onTriggered: pastille.serveurPret = true
    }
    Timer {
        interval: 4000
        running: true
        onTriggered: pastille.osdPret = true
    }

    LazyLoader {
        id: chargeurServeur
        active: pastille.serveurPret

        NotificationServer {
            keepOnReload: true
            bodySupported: true
            actionsSupported: true
            imageSupported: true
            inlineReplySupported: true
            persistenceSupported: true
            onNotification: n => {
                // Réglage par appli (Réglages › Notifications) : bloquées = jetées,
                // discrètes = dans l'historique sans s'afficher ni sonner.
                const appli = n.appName || n.desktopEntry || "";
                if (appli && !pastille.applisConnues[appli]) {
                    const c = Object.assign({}, pastille.applisConnues);
                    c[appli] = true;
                    pastille.applisConnues = c;
                    Quickshell.execDetached([Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-reglages", "notif-vue", appli, n.desktopEntry || ""]);
                }
                const regle = pastille.reglesApplis[appli] || "normales";
                if (regle === "bloquees") {
                    n.dismiss();
                    return;
                }
                // Même message répété (même appli, même titre, même texte) :
                // l'ancien disparaît, le nouveau porte « ×2 », « ×3 »…
                const cleN = (n.appName || "") + "|" + (n.summary || "") + "|" + (n.body || "");
                let fois = 1;
                for (const v of (pastille.notifications || [])) {
                    if (((v.appName || "") + "|" + (v.summary || "") + "|" + (v.body || "")) === cleN) {
                        fois += pastille.repetitions[v.id] || 1;
                        v.dismiss();
                    }
                }
                const r = Object.assign({}, pastille.repetitions);
                r[n.id] = fois;
                pastille.repetitions = r;
                n.tracked = true;
                const a = Object.assign({}, pastille.arrivees);
                a[n.id] = new Date();
                pastille.arrivees = a;
                if (!pastille.historique)
                    pastille.nonVues = Object.assign({}, pastille.nonVues, { [n.id]: true });
                if (regle !== "discretes" && (!pastille.silence || Number(n.urgency) === 2)) {
                    pastille.montrerNotif(n);
                    Sons.jouer(Number(n.urgency) === 2 ? "alerte" : "notification");
                }
            }
        }
    }

    property var notificationsEssai: null   // banc d'essai uniquement
    readonly property var notifications: notificationsEssai || (chargeurServeur.item ? chargeurServeur.item.trackedNotifications.values.slice().reverse() : [])

    property var repetitions: ({})
    // Réglages par appli (reglages.json › notifications.applis) et applis déjà vues
    property var reglesApplis: ({})
    property var applisConnues: ({})
    FileView {
        path: Quickshell.env("HOME") + "/.local/state/foyer/notif-applis.json"
        printErrors: false
        onLoaded: {
            try {
                const c = {};
                for (const k of Object.keys(JSON.parse(text())))
                    c[k] = true;
                pastille.applisConnues = c;
            } catch (e) {}
        }
    }

    // Code de vérification (4 à 8 chiffres près de « code », « OTP »…) et lien
    function codeDe(n) {
        if (!n)
            return "";
        const t = (n.summary || "") + " " + (n.body || "");
        const m = t.match(/(?:code|otp|pin|v[ée]rification|verification|confirmation|connexion)[^0-9]{0,40}(\d{3}[ -]?\d{3}|\d{4,8})/i)
            || t.match(/(?:^|\s)(\d{6})(?:\s|$|[.,])/);
        return m ? m[1].replace(/[ -]/g, "") : "";
    }
    function lienDe(n) {
        if (!n)
            return "";
        const m = ((n.body || "") + " " + (n.summary || "")).match(/https?:\/\/[^\s"'<>]+/);
        return m ? m[0] : "";
    }
    function copier(texte) {
        Quickshell.execDetached(["wl-copy", texte]);
        Quickshell.execDetached(["notify-send", "-a", "Foyer", "-t", "1500", "Copié", texte]);
    }
    function actionsDe(n) {
        return n && n.actions ? n.actions.filter(a => a.identifier !== "default" && a.text) : [];
    }

    // Historique groupé par expéditeur : en-tête d'appli, puis ses notifications
    readonly property var groupes: {
        const ordre = [], par = {};
        for (const n of notifications) {
            const app = n.appName || Langue.t("Système");
            if (!par[app]) {
                par[app] = [];
                ordre.push(app);
            }
            par[app].push(n);
        }
        const res = [];
        for (const app of ordre) {
            res.push({ entete: true, app: app, nombre: par[app].length, notifs: par[app] });
            for (const n of par[app])
                res.push({ entete: false, n: n });
        }
        return res;
    }

    // --- Affichage des notifications : une à la fois, les autres en file -------
    // Les suivantes attendent derrière (PilulePastille en montre les bords, deux
    // au plus, même si dix arrivent ensemble) et passent devant une à une.
    // Durée : celle demandée par l'appli (3 à 30 s), sinon le réglage (5, 8 ou
    // 12 s) ; urgente (batterie critique, appel) : 20 s. File chargée (3 et
    // plus) : 3 s chacune, pour ne pas y passer une minute. Souris dessus :
    // le temps s'arrête ; dépliée : au moins 10 s.
    property var fileNotifs: []
    property bool deplie: false
    property bool survolNotif: false
    property real restant: 0            // ms avant de passer à la suivante
    property real dureeNotif: 5000
    property int dureeChoisie: 5        // Réglages › Notifications
    FileView {
        path: Quickshell.env("HOME") + "/.config/foyer/reglages.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const r = JSON.parse(text());
                pastille.dureeChoisie = (r.notifications && r.notifications.duree) || 5;
                pastille.reglesApplis = (r.notifications && r.notifications.applis) || {};
            } catch (e) {}
        }
    }
    function dureeDe(n) {
        if (Number(n.urgency) === 2)
            return 20000;
        if (fileNotifs.length >= 3)
            return 3000;
        const t = Number(n.expireTimeout || 0);
        if (t > 0)
            return Math.max(3000, Math.min(30000, t < 100 ? t * 1000 : t));
        return dureeChoisie * 1000;
    }
    function montrerNotif(n) {
        if (mode === "notif" && notifCourante) {
            fileNotifs = fileNotifs.concat([n]);
            return;
        }
        afficherNotif(n);
    }
    function afficherNotif(n) {
        notifCourante = n;
        deplie = false;
        dureeNotif = dureeDe(n);
        restant = dureeNotif;
        mode = "notif";
    }
    // Notification suivante de la file (celles fermées entre-temps sont sautées)
    function notifSuivante() {
        deplie = false;
        let f = fileNotifs.slice();
        while (f.length > 0 && !(f[0] && f[0].tracked !== false))
            f.shift();
        if (f.length > 0) {
            const n = f.shift();
            fileNotifs = f;
            afficherNotif(n);
        } else {
            fileNotifs = [];
            notifCourante = null;
            if (mode === "notif")
                mode = "";
        }
    }
    Timer {
        interval: 100
        repeat: true
        running: pastille.mode === "notif"
        onTriggered: {
            if (pastille.survolNotif)
                return;
            pastille.restant -= interval;
            if (pastille.restant <= 0)
                pastille.notifSuivante();
        }
    }
    // Dépliable : texte coupé, boutons d'action ou réponse possible
    function aDeplier(n) {
        if (!n)
            return false;
        const texte = [n.appName ? n.summary : "", n.body].filter(x => x).join(" — ");
        return texte.length > 58 || actionsDe(n).length > 0 || !!n.hasInlineReply;
    }
    // Clic sur la notification : d'abord la déplier (s'il y a plus à voir),
    // ensuite ouvrir l'appli.
    function clicNotif() {
        const n = notifCourante;
        if (!n)
            return;
        if (!deplie && aDeplier(n)) {
            deplie = true;
            restant = Math.max(restant, 10000);   // le temps de lire (et figé sous la souris)
            return;
        }
        ouvrirNotif(n);
        notifSuivante();
    }

    function montrerOsd(m) {
        if (!osdPret)
            return;
        if (mode === "notif" && m !== "batterie")
            return;  // une notification en cours garde la priorité
        mode = m;
        minuteur.interval = m === "batterie" ? 9000 : 2600;
        minuteur.restart();
    }

    Timer {
        id: minuteur
        onTriggered: {
            pastille.mode = "";
            // Un affichage (batterie…) a pu passer devant une notification : on
            // reprend la file là où elle en était.
            if (pastille.fileNotifs.length > 0)
                pastille.notifSuivante();
        }
    }

    // ===================== Présentation, veille, enregistrement, mises à jour =====
    // Mode présentation : dès qu'un second écran (vidéoprojecteur) est actif, les
    // notifications se taisent et la veille est bloquée, comme sur Mac. Un clic sur
    // le témoin le désactive jusqu'au prochain branchement.
    readonly property int nbEcrans: Hyprland.monitors.values.length
    readonly property int nbExternes: Hyprland.monitors.values.filter(m => !/^(eDP|LVDS|DSI)/.test(m.name)).length
    readonly property bool portable: !!(UPower.displayDevice && UPower.displayDevice.isLaptopBattery)
    property bool presentationIgnoree: false
    // Portable : un écran externe actif suffit (même « projecteur seul »).
    // PC fixe : il faut au moins deux écrans.
    readonly property bool presentation: (portable ? nbExternes > 0 : nbEcrans > 1) && !presentationIgnoree
    readonly property bool silence: nePasDeranger || presentation
    property bool eveille: false              // « Rester éveillé »
    property bool enregistre: false           // enregistrement de l'écran en cours
    property string fichierVideo: ""
    property int secondesEnregistrement: 0
    property int majDispo: 0
    property string messageProjection: ""
    property string modeProjection: "interne"
    property int choixProjection: 0
    readonly property var modesProjection: [
        { id: "interne", nom: Langue.t("Écran du PC") },
        { id: "dupliquer", nom: Langue.t("Dupliquer") },
        { id: "etendre", nom: Langue.t("Étendre") },
        { id: "externe", nom: Langue.t("Projecteur seul") }
    ]

    property int externesAvant: 0
    onNbExternesChanged: {
        const plus = nbExternes > externesAvant;
        externesAvant = nbExternes;
        if (plus) {
            presentationIgnoree = false;
            // Écran branché : on propose tout de suite le choix d'affichage.
            if (osdPret)
                projection();
        }
    }

    // Bloque la mise en veille (hypridle respecte les verrous de systemd-inhibit).
    Process {
        running: pastille.eveille || pastille.presentation || pastille.enregistre
        command: ["systemd-inhibit", "--what=idle", "--who=Foyer", "--why=Présentation, enregistrement ou « rester éveillé »", "sleep", "infinity"]
    }

    // Écran externe débranché : l'écran du PC est rallumé s'il était éteint.
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name === "monitorremoved" || ev.name === "monitorremovedv2")
                Quickshell.execDetached([pastille.reglages, "projection", "retour"]);
        }
    }

    // --- Super+P : choix d'affichage --------------------------------------------
    // Premier appui : affiche le mode actuel. Appuis suivants : mode suivant.
    // Sans nouvel appui pendant 1,5 s, le mode choisi s'applique.
    // Outils de présentation (clic sur le témoin « Présentation »)
    function ouvrirOutils() {
        mode = "outils";
        minuteur.interval = 8000;
        minuteur.restart();
    }
    function outil(id) {
        minuteur.interval = 2500;
        minuteur.restart();
        if (!projecteur)
            return;
        switch (id) {
        case "noir":
            projecteur.noir();
            break;
        case "fige":
            projecteur.figer();
            break;
        case "loupe":
            projecteur.basculerLoupe();
            break;
        case "fin":
            projecteur.reprendre();
            projecteur.regler(1);
            presentationIgnoree = true;
            mode = "";
            break;
        }
    }

    function projection() {
        if (mode === "projection") {
            choixProjection = (choixProjection + 1) % modesProjection.length;
            minuteur.restart();
            applicationProjection.restart();
            return;
        }
        lectureProjection.lancer();
    }
    function appliquerProjection(i) {
        applicationProjection.stop();
        choixProjection = i;
        const id = modesProjection[i].id;
        if (id !== modeProjection) {
            modeProjection = id;
            Quickshell.execDetached([reglages, "projection", id]);
        }
        minuteur.interval = 900;
        minuteur.restart();
    }
    Commande {
        id: lectureProjection
        nom: "projection"
        format: "texte"
        commande: [pastille.reglages, "projection", "etat"]
        onResultat: text => {
                let e = { mode: "interne", externes: 0 };
                try {
                    e = JSON.parse(text);
                } catch (err) {}
                pastille.modeProjection = e.mode;
                pastille.messageProjection = e.externes > 0 ? "" : Langue.t("Aucun écran externe : branche un vidéoprojecteur ou un écran.");
                pastille.choixProjection = Math.max(0, pastille.modesProjection.findIndex(m => m.id === e.mode));
                pastille.mode = "projection";
                minuteur.interval = e.externes > 0 ? 6000 : 3000;
                minuteur.restart();
            }
    }
    Timer {
        id: applicationProjection
        interval: 1500
        onTriggered: pastille.appliquerProjection(pastille.choixProjection)
    }

    // --- Enregistrement de l'écran (wf-recorder) ---------------------------------
    function enregistrer(zone) {
        if (enregistre) {
            Quickshell.execDetached(["pkill", "-INT", "-x", "wf-recorder"]);
            return;
        }
        fichierVideo = "";
        secondesEnregistrement = 0;
        const prep = 'd="$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Vidéos")/Enregistrements"; mkdir -p "$d"; '
            + 'f="$d/enregistrement-$(date +%F-%H%M%S).mp4"; ';
        const fin = zone
            ? 'g="$(slurp)" || exit 3; echo "$f"; exec wf-recorder -g "$g" -f "$f"'
            : 'o="$(hyprctl -j activeworkspace | sed -n \'s/.*"monitor": *"\\([^"]*\\)".*/\\1/p\' | head -1)"; echo "$f"; exec wf-recorder ${o:+-o "$o"} -f "$f"';
        enregistreur.command = ["sh", "-c", prep + fin];
        enregistreur.running = true;
    }
    Process {
        id: enregistreur
        stdout: SplitParser {
            onRead: ligne => {
                if (!pastille.fichierVideo) {
                    pastille.fichierVideo = ligne;
                    pastille.enregistre = true;
                }
            }
        }
        onExited: code => {
            const avait = pastille.enregistre;
            pastille.enregistre = false;
            if (avait && pastille.fichierVideo)
                Quickshell.execDetached(["notify-send", "-i", "media-record", "Enregistrement terminé", pastille.fichierVideo.replace(Quickshell.env("HOME"), "~")]);
            else if (code !== 3 && code !== 0)
                Quickshell.execDetached(["notify-send", "Foyer", "L'enregistrement n'a pas pu démarrer (wf-recorder)."]);
        }
    }
    Timer {
        interval: 1000
        repeat: true
        running: pastille.enregistre
        onTriggered: pastille.secondesEnregistrement++
    }
    function duree(s) {
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // --- Mises à jour disponibles : vérifiées 2 min après l'ouverture de session,
    // puis toutes les 3 heures. Une notification quand il y en a de nouvelles.
    Timer {
        interval: 120000
        running: true
        onTriggered: verifMaj.lancer()
    }
    Timer {
        interval: 3 * 3600 * 1000
        repeat: true
        running: true
        onTriggered: verifMaj.lancer()
    }
    Commande {
        id: verifMaj
        nom: "mises à jour disponibles"
        format: "texte"
        commande: [pastille.reglages, "maj-dispo"]
        onResultat: text => {
                try {
                    const n = JSON.parse(text).total || 0;
                    if (n > pastille.majDispo && n > 0)
                        Quickshell.execDetached(["notify-send", "-i", "system-software-update", "Mises à jour disponibles", n + (n > 1 ? " mises à jour" : " mise à jour") + " : tape « mise à jour » dans le hub."]);
                    pastille.majDispo = n;
                } catch (e) {}
            }
    }
    function mettreAJour() {
        Quickshell.execDetached([Foyer.lanceur, "--", "foot", "-T", "Mise à jour de Foyer", "sh", "-c",
            '"$HOME/.local/share/foyer/bin/foyer" update; echo; read -r -p Langue.t("Terminé. Entrée pour fermer.") _']);
        majDispo = 0;
    }

    function basculerHistorique() {
        historique = !historique;
        if (historique) {
            nonVues = {};
            mode = "";
        }
    }

    function heure(n) {
        const d = n ? arrivees[n.id] : null;
        return d ? Qt.formatDateTime(d, "HH:mm") : "";
    }

    // Icône d'une notification, dans l'ordre : l'image jointe (pochette,
    // photo), l'icône donnée par l'appli, celle de son entrée de bureau
    // (« desktop-entry », que Firefox, Signal… envoient au lieu d'une icône),
    // puis l'appli dont le nom correspond. IconesApps trouve aussi les icônes
    // installées après le démarrage du hub. Rien : chaîne vide (initiale).
    function icone(n) {
        if (!n)
            return "";
        const url = c => c.startsWith("/") ? "file://" + c : c;
        if (n.image)
            return url(n.image);
        if (n.appIcon) {
            if (n.appIcon.startsWith("/") || n.appIcon.includes("://"))
                return url(n.appIcon);
            const c = IconesApps.chemin(n.appIcon);
            if (c)
                return c;
        }
        const entree = n.desktopEntry ? DesktopEntries.byId(n.desktopEntry) : null;
        if (entree && entree.icon)
            return IconesApps.chemin(entree.icon);
        const nom = String(n.appName || "").toLowerCase();
        if (nom) {
            const app = DesktopEntries.applications.values.find(a => String(a.name).toLowerCase() === nom
                || String(a.id).toLowerCase().replace(/\.desktop$/, "") === nom);
            if (app && app.icon)
                return IconesApps.chemin(app.icon);
        }
        return "";
    }

    function ouvrirNotif(n) {
        const defaut = (n.actions || []).find(a => a.identifier === "default");
        if (defaut)
            defaut.invoke();
        n.dismiss();
    }

    // --- Volume (PipeWire) ------------------------------------------------------
    readonly property var sortie: Pipewire.defaultAudioSink
    PwObjectTracker {
        objects: [pastille.sortie]
    }
    readonly property real volume: sortie && sortie.audio ? sortie.audio.volume : 0
    readonly property bool muet: sortie && sortie.audio ? sortie.audio.muted : false
    onVolumeChanged: montrerOsd("volume")
    onMuetChanged: montrerOsd("volume")

    // --- Volume d'enceintes réseau (Sonos) --------------------------------------
    // Pendant une diffusion, les touches de volume règlent les enceintes
    // (bin/foyer-volume → foyer-sonos), qui appellent volumeExterne par IPC.
    property int volumeExterne: 0
    property bool muetExterne: false
    property string nomExterne: ""
    function montrerVolumeExterne(v, m, nom) {
        volumeExterne = v;
        muetExterne = m;
        nomExterne = nom;
        montrerOsd("volumeExterne");
    }

    // --- Luminosité (appelée par les touches, via IPC) --------------------------
    Process {
        id: lireLum
        command: [Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-luminosite", "-m"]
        stdout: SplitParser {
            onRead: data => {
                const champs = data.split(",");
                if (champs.length >= 4)
                    pastille.niveauLum = parseInt(champs[3]);
            }
        }
        onExited: pastille.montrerOsd("luminosite")
    }
    function luminosite() {
        lireLum.running = false;
        lireLum.running = true;
    }

    // --- Batterie faible ---------------------------------------------------------
    readonly property var batt: UPower.displayDevice
    readonly property real pctBatt: batt ? batt.percentage : 1
    property bool alerteBatterie: false
    onPctBattChanged: verifierBatterie()
    Connections {
        target: UPower
        function onOnBatteryChanged() {
            pastille.verifierBatterie();
        }
    }
    function verifierBatterie() {
        if (!batt || !batt.isLaptopBattery)
            return;
        if (!UPower.onBattery) {
            alerteBatterie = false;
            return;
        }
        if (pctBatt <= 0.10 && !alerteBatterie) {
            alerteBatterie = true;
            montrerOsd("batterie");
        }
    }

    // --- Témoins vie privée (flux PipeWire qui enregistrent) ---------------------
    readonly property var flux: Pipewire.nodes.values.filter(n => n.isStream)
    PwObjectTracker {
        objects: pastille.flux
    }
    function proprietes(n) {
        return n.properties || {};
    }
    function ignore(n) {
        const p = proprietes(n);
        const app = String(p["application.name"] || "").toLowerCase();
        return p["stream.capture.sink"] === "true" || app.includes("cava") || app.includes("quickshell") || app.includes("pavucontrol");
    }
    readonly property var micros: flux.filter(n => proprietes(n)["media.class"] === "Stream/Input/Audio" && !ignore(n))
    readonly property var videos: flux.filter(n => proprietes(n)["media.class"] === "Stream/Input/Video" && !ignore(n))
    function nomsApplis(liste) {
        return liste.map(n => proprietes(n)["application.name"] || n.description || n.name).filter((x, i, t) => x && t.indexOf(x) === i).join(", ");
    }
    readonly property bool temoins: micros.length > 0 || videos.length > 0 || enregistre || presentation || eveille || disques.length > 0 || etatProjecteur !== ""

    // --- Clés USB et disques externes : témoin disquette, clic = éjecter ----------
    property var disques: []
    property string ejection: ""          // disque en cours d'éjection
    Timer {
        interval: 3000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: lectureDisques.lancer()
    }
    Commande {
        id: lectureDisques
        nom: "disques"
        format: "texte"
        commande: [pastille.reglages, "disques"]
        onResultat: text => {
                try {
                    const d = JSON.parse(text);
                    if (JSON.stringify(d) !== JSON.stringify(pastille.disques))
                        pastille.disques = d;
                } catch (e) {}
            }
    }
    Process {
        id: ejecteur
        property string nom: ""
        stderr: StdioCollector { id: erreurEjection }
        onExited: code => {
            pastille.ejection = "";
            Quickshell.execDetached(["notify-send", "-i", "media-removable", code === 0 ? "Tu peux retirer « " + ejecteur.nom + " »" : "Éjection impossible",
                code === 0 ? Langue.t("Les fichiers sont bien écrits.") : (erreurEjection.text.trim() || Langue.t("Un fichier est peut-être encore ouvert."))]);
            lectureDisques.lancer();
        }
    }
    function ejecter(d) {
        if (ejection)
            return;
        ejection = d.chemin;
        ejecteur.nom = d.nom;
        ejecteur.command = [reglages, "ejecter", d.chemin];
        ejecteur.running = true;
    }

    // Au repos (rien à montrer), la pastille disparaît. Elle revient pour une
    // notification, un affichage, un témoin, des notifications non lues, ou quand
    // la souris passe tout en bas au centre de l'écran.
    property bool survolBas: false
    readonly property bool active: mode !== "" || historique || temoins || nonLues > 0 || survolBas
    readonly property int dureeAnim: Math.round(Theme.duree * 1.5)
    Timer {
        id: delaiDisparition
        interval: 700
        onTriggered: pastille.survolBas = false
    }

    // --- Taille de la pilule selon ce qu'elle montre -----------------------------
    readonly property size taille: {
        switch (mode) {
        case "notif":
            return Qt.size(460, deplie ? Math.min(320, pilule.hauteurDepliee) : 64);
        case "volume":
        case "luminosite":
            return Qt.size(348, 52);
        case "volumeExterne":
            return Qt.size(420, 52);
        case "batterie":
            return Qt.size(440, 60);
        case "projection":
            return Qt.size(messageProjection ? 440 : 500, messageProjection ? 52 : 60);
        case "outils":
            return Qt.size(596, 60);
        }
        return Qt.size(52 + (temoins ? pilule.largeurTemoins + 12 : 0) + (nonLues > 0 ? 22 : 0), 36);
    }

    // Zone qui reçoit la souris : la pilule, plus l'historique s'il est ouvert.
    Item {
        id: zone
        readonly property real largeur: pastille.active ? Math.max(pilule.width, panneau.visible ? panneau.width : 0) : 280
        x: (pastille.width - largeur) / 2
        y: !pastille.active ? pastille.height - 8 : (panneau.visible ? panneau.y : pilule.y)
        width: largeur
        height: pastille.height - y
        // Survol : fait apparaître la pastille (bande fine tout en bas quand elle est cachée)
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onContainsMouseChanged: {
                if (containsMouse) {
                    delaiDisparition.stop();
                    pastille.survolBas = true;
                } else {
                    delaiDisparition.restart();
                }
            }
        }
    }

    // ===================== La pilule =====================
    // Notifications en attente : leurs bords dépassent derrière la pilule (deux
    // au plus, qu'il en attende deux ou dix). Pas de texte : la pile se voit.
    // Coupés au ras du haut de la pilule : elle est translucide, ils ne doivent
    // pas transparaître derrière son texte.
    Item {
        x: 0
        width: pastille.width
        y: 0
        height: pilule.y + 4
        clip: true
        Repeater {
            model: pastille.mode === "notif" ? Math.min(2, pastille.fileNotifs.length) : 0
            delegate: Rectangle {
                required property int index
                readonly property int rang: index + 1          // 1 : juste derrière
                x: (pastille.width - width) / 2
                y: pilule.y - rang * 7
                width: pilule.width * (1 - rang * 0.06)
                height: 40
                radius: 20
                color: Theme.panneau
                border.width: 1
                border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.35)
                opacity: rang === 1 ? 0.85 : 0.6
                z: -rang
            }
        }
    }
    PilulePastille {
        id: pilule
        pastille: soi
    }

    // ===================== L'historique =====================
    HistoriquePastille {
        id: panneau
        pastille: soi
        pilule: pastille.laPilule
    }


}
