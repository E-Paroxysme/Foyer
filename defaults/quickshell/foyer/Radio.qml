// Géré par Foyer. La radio (webradios) : écoute par mpv, en arrière-plan, même
// hub fermé. Stations : ~/.config/foyer/radios.json (créé avec quelques
// stations françaises ; tu peux en ajouter : nom, court, url).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: radio
    property var stations: defaut
    property int choix: 0
    property bool enEcoute: false
    property string titre: ""             // titre diffusé (quand la station l'annonce)
    property string erreur: ""
    readonly property var station: stations.length > 0 ? stations[Math.min(choix, stations.length - 1)] : null
    readonly property string fichier: Quickshell.env("HOME") + "/.config/foyer/radios.json"
    readonly property var defaut: [
        { nom: "FIP", court: "FIP", url: "https://icecast.radiofrance.fr/fip-hifi.aac" },
        { nom: "France Inter", court: "INTER", url: "https://icecast.radiofrance.fr/franceinter-hifi.aac" },
        { nom: "France Culture", court: "CULTURE", url: "https://icecast.radiofrance.fr/franceculture-hifi.aac" },
        { nom: "France Musique", court: Langue.t("MUSIQUE"), url: "https://icecast.radiofrance.fr/francemusique-hifi.aac" },
        { nom: "Radio Nova", court: "NOVA", url: "https://novazz.ice.infomaniak.ch/novazz-128.mp3" }
    ]

    FileView {
        path: radio.fichier
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text());
                const l = (Array.isArray(d) ? d : d.stations || []).filter(s => s && s.url);
                if (l.length > 0)
                    radio.stations = l;
            } catch (e) {
                console.warn("radios.json illisible : " + e);
            }
        }
        onLoadFailed: Quickshell.execDetached(["sh", "-c", "[ -e \"$1\" ] || printf '%s\\n' \"$2\" > \"$1\"", "_", radio.fichier,
            JSON.stringify({ description: Langue.t("Stations de la radio Foyer : nom, court (nom affiché sur le cadran), url du flux."), stations: radio.defaut }, null, 2)])
    }

    Process {
        id: mpv
        running: radio.enEcoute && radio.station !== null
        command: ["mpv", "--no-video", "--msg-level=all=no,display-tags=info",
            "--display-tags=icy-title", "--title=Radio Foyer", "--force-media-title=" + (radio.station ? radio.station.nom : ""),
            radio.station ? radio.station.url : ""]
        // Le titre diffusé arrive dans les messages de mpv (selon la version,
        // sur l'une ou l'autre sortie).
        stdout: SplitParser {
            onRead: data => radio.lireTitre(data)
        }
        stderr: SplitParser {
            onRead: data => radio.lireTitre(data)
        }
        onExited: code => {
            if (radio.enEcoute && code !== 0 && code !== 4) {
                radio.erreur = Langue.t("Station injoignable");
                radio.enEcoute = false;
            }
        }
    }

    function lireTitre(ligne) {
        const m = ligne.match(/icy-title:\s*(.*)$/i);
        if (m)
            titre = m[1].trim();
    }
    function ecouter(i) {
        if (i !== undefined && i !== choix) {
            titre = "";
            if (enEcoute) {
                enEcoute = false;
                choix = i;
                Qt.callLater(() => radio.enEcoute = true);
                return;
            }
            choix = i;
        }
        erreur = "";
        enEcoute = true;
    }
    function arreter() {
        enEcoute = false;
        titre = "";
    }
    function basculer() {
        if (enEcoute)
            arreter();
        else
            ecouter();
    }
}
