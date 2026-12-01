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

    property bool historique: false
    property bool nePasDeranger: false
    property string mode: ""            // "" | notif | volume | luminosite | batterie | projection | outils
    property var projecteur: null       // Projecteur.qml : écran noir, image figée, loupe
    readonly property string etatProjecteur: projecteur ? projecteur.etat : ""
    property var notifCourante: null
    property int nonLues: 0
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
    WlrLayershell.keyboardFocus: historique ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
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
            onNotification: n => {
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
                    pastille.nonLues++;
                if (!pastille.silence || Number(n.urgency) === 2) {
                    pastille.montrerNotif(n);
                    Sons.jouer(Number(n.urgency) === 2 ? "alerte" : "notification");
                }
            }
        }
    }

    property var notificationsEssai: null   // banc d'essai uniquement
    readonly property var notifications: notificationsEssai || (chargeurServeur.item ? chargeurServeur.item.trackedNotifications.values.slice().reverse() : [])

    property var repetitions: ({})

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

    function montrerNotif(n) {
        notifCourante = n;
        mode = "notif";
        minuteur.interval = 5000;
        minuteur.restart();
    }

    function montrerOsd(m) {
        if (!osdPret)
            return;
        if (mode === "notif" && minuteur.running && m !== "batterie")
            return;  // une notification en cours garde la priorité
        mode = m;
        minuteur.interval = m === "batterie" ? 9000 : 2600;
        minuteur.restart();
    }

    Timer {
        id: minuteur
        onTriggered: pastille.mode = ""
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
        lectureProjection.running = false;
        lectureProjection.running = true;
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
    Process {
        id: lectureProjection
        command: [pastille.reglages, "projection", "etat"]
        stdout: StdioCollector {
            onStreamFinished: {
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
        onTriggered: verifMaj.running = true
    }
    Timer {
        interval: 3 * 3600 * 1000
        repeat: true
        running: true
        onTriggered: verifMaj.running = true
    }
    Process {
        id: verifMaj
        command: [pastille.reglages, "maj-dispo"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const n = JSON.parse(text).total || 0;
                    if (n > pastille.majDispo && n > 0)
                        Quickshell.execDetached(["notify-send", "-i", "system-software-update", "Mises à jour disponibles", n + (n > 1 ? " mises à jour" : " mise à jour") + " : tape « mise à jour » dans le hub."]);
                    pastille.majDispo = n;
                } catch (e) {}
            }
        }
    }
    function mettreAJour() {
        Quickshell.execDetached(["uwsm", "app", "--", "foot", "-T", "Mise à jour de Foyer", "sh", "-c",
            '"$HOME/.local/share/foyer/bin/foyer" update; echo; read -r -p Langue.t("Terminé. Entrée pour fermer.") _']);
        majDispo = 0;
    }

    function basculerHistorique() {
        historique = !historique;
        if (historique) {
            nonLues = 0;
            mode = "";
        }
    }

    function heure(n) {
        const d = n ? arrivees[n.id] : null;
        return d ? Qt.formatDateTime(d, "HH:mm") : "";
    }

    function icone(n) {
        if (!n)
            return "";
        if (n.image)
            return n.image.startsWith("/") ? "file://" + n.image : n.image;
        if (n.appIcon)
            return n.appIcon.startsWith("/") ? "file://" + n.appIcon : Quickshell.iconPath(n.appIcon, true);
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
        onTriggered: if (!lectureDisques.running) lectureDisques.running = true
    }
    Process {
        id: lectureDisques
        command: [pastille.reglages, "disques"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    if (JSON.stringify(d) !== JSON.stringify(pastille.disques))
                        pastille.disques = d;
                } catch (e) {}
            }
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
            lectureDisques.running = true;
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
            return Qt.size(460, 64);
        case "volume":
        case "luminosite":
            return Qt.size(348, 52);
        case "batterie":
            return Qt.size(440, 60);
        case "projection":
            return Qt.size(messageProjection ? 440 : 500, messageProjection ? 52 : 60);
        case "outils":
            return Qt.size(596, 60);
        }
        return Qt.size(52 + (temoins ? rangTemoins.implicitWidth + 12 : 0) + (nonLues > 0 ? 22 : 0), 36);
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
    Rectangle {
        id: pilule
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        width: pastille.taille.width
        height: pastille.taille.height
        radius: height / 2
        opacity: pastille.active ? 1 : 0
        scale: pastille.active ? 1 : 0.6
        transformOrigin: Item.Bottom
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: pastille.dureeAnim * 0.6 }
        }
        Behavior on scale {
            NumberAnimation {
                duration: pastille.dureeAnim
                easing.type: Easing.OutBack
            }
        }
        color: Theme.panneau
        border.width: 1
        border.color: pastille.mode === "notif" || pastille.mode === "batterie" || pastille.historique ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55) : Theme.trait
        clip: true
        Behavior on width {
            NumberAnimation {
                duration: pastille.dureeAnim
                easing.type: Easing.OutBack
                easing.overshoot: 1.1
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: pastille.dureeAnim
                easing.type: Easing.OutBack
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (pastille.mode === "projection")
                    return;
                if (pastille.mode === "notif" && pastille.notifCourante) {
                    pastille.ouvrirNotif(pastille.notifCourante);
                    pastille.mode = "";
                } else {
                    pastille.basculerHistorique();
                }
            }
        }

        // Repos : le logo (éteint, ou allumé s'il y a des notifications non lues),
        // et les témoins vie privée s'ils sont actifs.
        Row {
            anchors.centerIn: parent
            spacing: 8
            opacity: pastille.mode === "" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: 160 }
            }
            Logo {
                anchors.verticalCenter: parent.verticalCenter
                allume: pastille.nonLues > 0
                taille: 18
            }
            Text {
                visible: pastille.nonLues > 0
                anchors.verticalCenter: parent.verticalCenter
                text: pastille.nonLues
                color: Theme.accentClair
                font.family: Theme.police
                font.pixelSize: 13
                font.weight: Font.Bold
            }
            Rectangle {
                visible: pastille.temoins
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 18
                color: Theme.trait
            }
            Row {
                id: rangTemoins
                visible: pastille.temoins
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Temoin {
                    visible: pastille.micros.length > 0
                    libelle: Langue.t("Micro")
                    couleur: Theme.accent
                    applis: pastille.nomsApplis(pastille.micros)
                }
                Temoin {
                    visible: pastille.videos.length > 0 && !pastille.enregistre
                    libelle: Langue.t("Caméra / écran")
                    couleur: Theme.accentClair
                    applis: pastille.nomsApplis(pastille.videos)
                }
                Temoin {
                    visible: pastille.enregistre
                    cliquable: true
                    libelle: Langue.t("Enregistrement ") + pastille.duree(pastille.secondesEnregistrement) + "  ■"
                    couleur: "#e5484d"
                    onClic: pastille.enregistrer(false)
                }
                // Projecteur en noir ou figé : bien visible sur ton écran, clic pour reprendre
                Temoin {
                    visible: pastille.etatProjecteur !== ""
                    cliquable: true
                    libelle: (pastille.etatProjecteur === "noir" ? Langue.t("Projecteur noir") : Langue.t("Projecteur figé")) + "  ▶"
                    couleur: Theme.accent
                    onClic: pastille.projecteur.reprendre()
                }
                // Présentation : clic pour les outils (noir, figer, loupe, fin)
                Temoin {
                    visible: pastille.presentation
                    cliquable: true
                    libelle: Langue.t("Présentation  ▾")
                    couleur: Theme.bouton
                    sombre: false
                    onClic: pastille.ouvrirOutils()
                }
                Repeater {
                    model: pastille.disques
                    delegate: Temoin {
                        required property var modelData
                        disquette: true
                        cliquable: true
                        libelle: pastille.ejection === modelData.chemin ? Langue.t("Éjection…") : (modelData.nom.length > 14 ? modelData.nom.slice(0, 13) + "…" : modelData.nom) + "  ⏏"
                        couleur: Theme.bouton
                        sombre: false
                        teinteDisquette: modelData.genre === "cle" ? Theme.accent : Theme.texte
                        onClic: pastille.ejecter(modelData)
                    }
                }
                Temoin {
                    visible: pastille.eveille && !pastille.presentation
                    cliquable: true
                    libelle: Langue.t("Éveillé")
                    couleur: Theme.bouton
                    sombre: false
                    onClic: pastille.eveille = false
                }
            }
        }

        // Notification
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 20
            spacing: 12
            opacity: pastille.mode === "notif" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: 200 }
            }
            Rectangle {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                radius: 20
                color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                Logo {
                    anchors.centerIn: parent
                    taille: 22
                    SequentialAnimation on scale {
                        running: pastille.mode === "notif" && !Theme.eco
                        loops: Animation.Infinite
                        NumberAnimation { to: 1.08; duration: 500; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.96; duration: 500; easing.type: Easing.InOutSine }
                    }
                }
            }
            Image {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                source: pastille.icone(pastille.notifCourante)
                sourceSize.width: 28
                sourceSize.height: 28
                visible: source != ""
            }
            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                Text {
                    text: pastille.notifCourante ? (pastille.notifCourante.appName || pastille.notifCourante.summary) : ""
                    color: Theme.texte
                    font.family: Theme.police
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: pastille.notifCourante ? [pastille.notifCourante.appName ? pastille.notifCourante.summary : "", pastille.notifCourante.body].filter(s => s).join(" — ") : ""
                    color: Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 13
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    Layout.fillWidth: true
                }
            }
            Text {
                visible: pastille.codeDe(pastille.notifCourante) === ""
                text: (pastille.repetitions[pastille.notifCourante ? pastille.notifCourante.id : -1] || 1) > 1 ? "×" + pastille.repetitions[pastille.notifCourante.id] : "maintenant"
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 12
            }
            Pilule {
                visible: pastille.codeDe(pastille.notifCourante) !== ""
                libelle: Langue.t("Copier ") + pastille.codeDe(pastille.notifCourante)
                actif: true
                onClic: {
                    pastille.copier(pastille.codeDe(pastille.notifCourante));
                    pastille.mode = "";
                }
            }
        }

        // Volume et luminosité
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 14
            opacity: pastille.mode === "volume" || pastille.mode === "luminosite" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: 200 }
            }
            Icone {
                nom: pastille.mode === "luminosite" ? "luminosite" : (pastille.muet ? "muet" : "volume")
                taille: 20
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 6
                radius: 3
                color: Theme.voile(0.14)
                Rectangle {
                    readonly property real niveau: pastille.mode === "luminosite" ? pastille.niveauLum / 100 : (pastille.muet ? 0 : Math.min(1, pastille.volume))
                    width: parent.width * niveau
                    height: parent.height
                    radius: 3
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Theme.accentFonce }
                        GradientStop { position: 0.6; color: Theme.accent }
                        GradientStop { position: 1; color: Theme.accentClair }
                    }
                    Behavior on width {
                        NumberAnimation { duration: 120 }
                    }
                }
            }
            Text {
                Layout.preferredWidth: 32
                horizontalAlignment: Text.AlignRight
                text: pastille.mode === "luminosite" ? pastille.niveauLum : (pastille.muet ? "—" : Math.round(pastille.volume * 100))
                color: Theme.texte
                font.family: Theme.police
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }

        // Choix d'affichage (Super+P)
        Item {
            anchors.fill: parent
            opacity: pastille.mode === "projection" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: 200 }
            }
            Text {
                visible: pastille.messageProjection !== ""
                anchors.centerIn: parent
                width: parent.width - 36
                horizontalAlignment: Text.AlignHCenter
                text: pastille.messageProjection
                color: Theme.texte
                font.family: Theme.police
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            Row {
                visible: pastille.messageProjection === ""
                anchors.centerIn: parent
                spacing: 6
                Repeater {
                    model: pastille.modesProjection
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool choisi: pastille.choixProjection === index
                        width: 112
                        height: 40
                        radius: 20
                        color: choisi ? Theme.accent : Theme.bouton
                        border.width: pastille.modeProjection === modelData.id && !choisi ? 1 : 0
                        border.color: Theme.accent
                        Behavior on color {
                            ColorAnimation { duration: 120 }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData.nom
                            color: parent.choisi ? Theme.surAccent : Theme.texte
                            font.family: Theme.police
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pastille.appliquerProjection(parent.index)
                        }
                    }
                }
            }
        }

        // Outils de présentation
        Row {
            anchors.centerIn: parent
            spacing: 6
            opacity: pastille.mode === "outils" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: 200 }
            }
            Repeater {
                model: [
                    { id: "noir", nom: Langue.t("Écran noir"), touche: "Super+Alt+B" },
                    { id: "fige", nom: Langue.t("Figer"), touche: "Super+Alt+F" },
                    { id: "loupe", nom: Langue.t("Loupe"), touche: "Super+Alt+Z" },
                    { id: "fin", nom: Langue.t("Fin"), touche: "" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool actif: (modelData.id === "noir" && pastille.etatProjecteur === "noir")
                        || (modelData.id === "fige" && pastille.etatProjecteur === "fige")
                        || (modelData.id === "loupe" && pastille.projecteur && pastille.projecteur.loupe > 1)
                    width: 136
                    height: 44
                    radius: 22
                    color: actif ? Theme.accent : (zoneOutil.containsMouse ? Theme.carteChoisie : Theme.bouton)
                    Column {
                        anchors.centerIn: parent
                        spacing: 0
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: parent.parent.modelData.nom
                            color: parent.parent.actif ? Theme.surAccent : Theme.texte
                            font.family: Theme.police
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Text {
                            visible: parent.parent.modelData.touche !== ""
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: parent.parent.modelData.touche
                            color: parent.parent.actif ? Theme.surAccent : Theme.discret
                            font.family: Theme.policeMono
                            font.pixelSize: 9
                        }
                    }
                    MouseArea {
                        id: zoneOutil
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pastille.outil(parent.modelData.id)
                    }
                }
            }
        }

        // Batterie faible
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 8
            spacing: 14
            opacity: pastille.mode === "batterie" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: 200 }
            }
            Icone {
                nom: "batterie"
                couleur: Theme.accent
                taille: 22
            }
            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                Text {
                    text: Langue.t("Batterie faible — ") + Math.round(pastille.pctBatt * 100) + " %"
                    color: Theme.texte
                    font.family: Theme.police
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }
                Text {
                    text: Langue.t("Branche le chargeur")
                    color: Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 12
                }
            }
            Rectangle {
                Layout.preferredHeight: 44
                Layout.preferredWidth: texteEco.implicitWidth + 32
                radius: 22
                color: Theme.accent
                Text {
                    id: texteEco
                    anchors.centerIn: parent
                    text: Langue.t("Économie d'énergie")
                    color: Theme.surAccent
                    font.family: Theme.police
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        Quickshell.execDetached(["powerprofilesctl", "set", "power-saver"]);
                        pastille.mode = "";
                    }
                }
            }
        }
    }

    // ===================== L'historique =====================
    Rectangle {
        id: panneau
        visible: pastille.historique
        width: 420
        height: Math.min(470, entetePanneau.height + 36 + (pastille.notifications.length === 0 ? 60 : listeNotifs.contentHeight))
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: pilule.top
        anchors.bottomMargin: 12
        radius: 26
        color: Theme.panneau
        border.width: 1
        border.color: Theme.trait
        focus: visible
        Keys.onEscapePressed: pastille.historique = false

        RowLayout {
            id: entetePanneau
            x: 18
            y: 16
            width: parent.width - 36
            height: 32
            spacing: 6
            Text {
                text: Langue.t("Notifications")
                color: Theme.texte
                font.family: Theme.police
                font.pixelSize: 15
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
            Pilule {
                libelle: pastille.nePasDeranger ? Langue.t("Ne pas déranger : oui") : Langue.t("Ne pas déranger")
                actif: pastille.nePasDeranger
                onClic: pastille.nePasDeranger = !pastille.nePasDeranger
            }
            Pilule {
                libelle: Langue.t("Tout effacer")
                onClic: {
                    for (const n of pastille.notifications.slice())
                        n.dismiss();
                }
            }
        }

        Text {
            visible: pastille.notifications.length === 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: entetePanneau.y + entetePanneau.height + 22
            text: Langue.t("Aucune notification")
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 13
        }

        ListView {
            id: listeNotifs
            x: 18
            y: entetePanneau.y + entetePanneau.height + 12
            width: parent.width - 36
            height: parent.height - y - 18
            clip: true
            spacing: 8
            model: pastille.groupes
            delegate: Item {
                id: elementListe
                required property var modelData
                width: listeNotifs.width
                height: modelData.entete ? 30 : carteNotif.height
                // En-tête de groupe : nom de l'appli, nombre, « effacer »
                RowLayout {
                    visible: elementListe.modelData.entete
                    anchors.fill: parent
                    anchors.leftMargin: 4
                    anchors.topMargin: 6
                    Text {
                        text: elementListe.modelData.app || ""
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: (elementListe.modelData.nombre || 0) > 1 ? String(elementListe.modelData.nombre) : ""
                        color: Theme.discret
                        font.family: Theme.police
                        font.pixelSize: 12
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        visible: (elementListe.modelData.nombre || 0) > 1
                        text: Langue.t("Effacer")
                        color: Theme.discret
                        font.family: Theme.police
                        font.pixelSize: 11
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                for (const n of elementListe.modelData.notifs.slice())
                                    n.dismiss();
                            }
                        }
                    }
                }
            Rectangle {
                id: carteNotif
                visible: !elementListe.modelData.entete
                readonly property var modelData: elementListe.modelData.entete ? null : elementListe.modelData.n
                readonly property string code: pastille.codeDe(modelData)
                readonly property string lien: pastille.lienDe(modelData)
                readonly property var actions: pastille.actionsDe(modelData)
                width: listeNotifs.width
                height: modelData ? contenuNotif.implicitHeight + 24 : 0
                radius: 16
                color: zoneNotif.containsMouse ? Theme.carteChoisie : Theme.carte

                RowLayout {
                    id: contenuNotif
                    x: 12
                    y: 12
                    width: parent.width - 24
                    spacing: 12
                    Image {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        Layout.alignment: Qt.AlignTop
                        source: pastille.icone(carteNotif.modelData)
                        sourceSize.width: 32
                        sourceSize.height: 32
                    }
                    ColumnLayout {
                        spacing: 2
                        Layout.fillWidth: true
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: carteNotif.modelData ? (carteNotif.modelData.summary || carteNotif.modelData.appName || "") : ""
                                color: Theme.texte
                                font.family: Theme.police
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                visible: carteNotif.modelData && (pastille.repetitions[carteNotif.modelData.id] || 1) > 1
                                text: carteNotif.modelData ? "×" + (pastille.repetitions[carteNotif.modelData.id] || 1) : ""
                                color: Theme.accentTexte
                                font.family: Theme.policeMono
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: pastille.heure(carteNotif.modelData)
                                color: Theme.discret
                                font.family: Theme.police
                                font.pixelSize: 11
                            }
                        }
                        Text {
                            visible: text !== ""
                            text: carteNotif.modelData ? (carteNotif.modelData.body || "") : ""
                            color: Theme.discret
                            font.family: Theme.police
                            font.pixelSize: 13
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            Layout.fillWidth: true
                        }
                        // Code, lien et boutons d'action, utilisables sur la carte
                        Flow {
                            visible: carteNotif.code !== "" || carteNotif.lien !== "" || carteNotif.actions.length > 0
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            spacing: 6
                            Pilule {
                                visible: carteNotif.code !== ""
                                libelle: Langue.t("Copier ") + carteNotif.code
                                actif: true
                                onClic: pastille.copier(carteNotif.code)
                            }
                            Pilule {
                                visible: carteNotif.lien !== ""
                                libelle: Langue.t("Ouvrir le lien")
                                onClic: {
                                    Quickshell.execDetached(["xdg-open", carteNotif.lien]);
                                    pastille.historique = false;
                                }
                            }
                            Repeater {
                                model: carteNotif.actions
                                delegate: Pilule {
                                    required property var modelData
                                    libelle: modelData.text
                                    onClic: modelData.invoke()
                                }
                            }
                        }
                    }
                    Bouton {
                        glyphe: "✕"
                        rond: true
                        Layout.alignment: Qt.AlignTop
                        onClic: carteNotif.modelData.dismiss()
                    }
                }
                MouseArea {
                    id: zoneNotif
                    z: -1
                    anchors.fill: parent
                    anchors.rightMargin: 48
                    hoverEnabled: true
                    onClicked: if (carteNotif.modelData) pastille.ouvrirNotif(carteNotif.modelData)
                }
            }
            }
        }
    }

    component Temoin: Rectangle {
        id: temoin
        property string libelle
        property color couleur
        property string applis
        property bool sombre: true           // texte foncé sur couleur vive
        property bool cliquable: false
        property bool disquette: false       // clé USB / disque : petite disquette
        property color teinteDisquette: Theme.accent
        signal clic
        implicitWidth: texteTemoin.implicitWidth + 18 + (disquette ? 16 : 0)
        implicitHeight: 22
        radius: 11
        color: couleur
        // Disquette : coque, volet métallique, étiquette (orange pour une clé)
        Item {
            visible: temoin.disquette
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 13
            height: 13
            Rectangle { anchors.fill: parent; radius: 1.5; color: "transparent"; border.width: 1.4; border.color: Theme.texte }
            Rectangle { x: 3; y: 0; width: 6; height: 4.5; color: "transparent"; border.width: 1.2; border.color: Theme.texte }
            Rectangle { x: 2.5; y: 7; width: 8; height: 5; color: temoin.teinteDisquette }
        }
        Text {
            id: texteTemoin
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: temoin.disquette ? 8 : 0
            text: (temoin.disquette ? "" : "● ") + parent.libelle
            color: temoin.sombre ? "#1a1210" : Theme.texte
            font.pixelSize: 11
            font.weight: Font.Bold
        }
        MouseArea {
            anchors.fill: parent
            enabled: temoin.cliquable
            cursorShape: Qt.PointingHandCursor
            onClicked: temoin.clic()
        }
    }

    component Pilule: Rectangle {
        property string libelle
        property bool actif: false
        signal clic
        implicitWidth: textePilule.implicitWidth + 24
        implicitHeight: 30
        radius: 15
        color: actif ? Theme.accent : Theme.bouton
        Text {
            id: textePilule
            anchors.centerIn: parent
            text: parent.libelle
            color: parent.actif ? Theme.surAccent : Theme.texte
            font.family: Theme.police
            font.pixelSize: 12
            font.weight: Font.Medium
        }
        MouseArea {
            anchors.fill: parent
            onClicked: parent.clic()
        }
    }
}
