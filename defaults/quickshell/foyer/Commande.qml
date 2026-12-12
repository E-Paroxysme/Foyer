// Géré par Foyer. Toutes les commandes que l'interface lance pour LIRE un état
// (sondes, météo, Bluetooth, recherche…) passent par ce composant, au lieu
// d'un Process écrit à la main dans chaque module. Il apporte :
//   - un délai maximal : une commande bloquée est arrêtée et signalée ;
//   - pas de doublon : relancer pendant une lecture ne lance rien de plus
//     (la lecture est refaite une fois, à la fin de la première) ;
//   - la cadence (intervalle) seulement quand « actif » (hub ouvert…) ;
//   - le décodage de la sortie (JSON, texte, lignes) fait une seule fois ;
//   - les erreurs consignées au même endroit (JournalHub), lisibles par
//     « foyer verifier ».
// Les actions longues (installer, compiler) ne passent pas par ici mais par
// bin/foyer-taches (elles doivent survivre au hub).
//
//   Commande {
//       nom: "météo"
//       commande: [outil, "meteo"]
//       intervalle: 30 * 60000          // 0 : seulement sur lancer()
//       actif: hub.ouvert
//       onResultat: d => hub.meteo = d  // d : objet JSON (format: "json")
//   }
//   Flux continu (une ligne JSON à la fois, tant que « actif ») :
//   Commande { flux: true; actif: …; commande: [...]; onLigne: d => … }
import QtQuick
import Quickshell.Io

Item {
    id: cmd
    visible: false

    // --- Réglages ---------------------------------------------------------
    property string nom: ""                 // pour le journal (« météo », « bluetooth »…)
    property var commande: []
    property bool actif: true
    property int intervalle: 0              // ms ; relance périodique tant que actif
    property bool auDemarrage: false        // lancer dès que actif devient vrai
    property int delai: 20000               // ms ; au-delà, la commande est arrêtée
    property string format: "json"          // json | texte | lignes (tableau de lignes)
    property bool flux: false               // processus continu : une ligne à la fois (onLigne)
    property string entree: ""              // texte envoyé sur l'entrée standard (mot de passe…)
    property bool silencieux: false         // échec attendu (outil absent) : pas de journal

    // --- État -------------------------------------------------------------
    readonly property bool enCours: proc.running
    property string erreur: ""              // dernière erreur ("" si la dernière lecture a réussi)
    property double reussiLe: 0             // Date.now() de la dernière réussite

    signal resultat(var donnees)
    signal ligne(var donnees)
    signal echec(string raison)
    signal finie(int code)

    property bool _encore: false
    property var _args: null
    property var _lignes: []
    property bool _depasse: false
    property bool _arrete: false            // arrêtée exprès : pas d'erreur

    function lancer(args) {
        if (flux) return;
        _args = args !== undefined ? args : null;   // arguments en plus, pour cette lecture
        if (proc.running) { _encore = true; return; }
        _demarrer();
    }
    function arreter() {
        _encore = false;
        if (proc.running) { _arrete = true; proc.running = false; }
    }
    function _demarrer() {
        _encore = false;
        _depasse = false;
        _arrete = false;
        _lignes = [];
        proc.command = _args !== null ? commande.concat(_args) : commande;
        proc.running = true;
    }
    function _signaler(raison) {
        erreur = raison;
        if (!silencieux) JournalHub.noter(nom || String(commande[0] || "?").split("/").pop(), raison);
        echec(raison);
    }
    function _decoder(t) {
        if (format === "texte") return t;
        if (format === "lignes") return t.split("\n").filter(l => l !== "");
        return JSON.parse(t);
    }

    Process {
        id: proc
        running: cmd.flux && cmd.actif && cmd.commande.length > 0
        command: cmd.commande
        stdinEnabled: cmd.entree !== ""
        onStarted: {
            if (cmd.entree !== "") write(cmd.entree + "\n");
            if (!cmd.flux) garde.restart();
        }
        stdout: SplitParser {
            onRead: data => {
                if (!cmd.flux) { cmd._lignes.push(data); return; }
                try {
                    cmd.ligne(cmd.format === "json" ? JSON.parse(data) : data);
                    cmd.erreur = "";
                    cmd.reussiLe = Date.now();
                } catch (e) {}
            }
        }
        stderr: StdioCollector { id: sortieErreur }
        onExited: code => {
            garde.stop();
            cmd.finie(code);
            if (cmd.flux) {
                // Flux arrêté tout seul alors qu'on l'attendait : c'est une panne
                if (cmd.actif && code !== 0) cmd._signaler("arrêt (code " + code + ")");
                return;
            }
            if (cmd._arrete) {
                cmd._arrete = false;
            } else if (cmd._depasse) {
                cmd._signaler("délai dépassé (" + Math.round(cmd.delai / 1000) + " s)");
            } else if (code !== 0) {
                const l = sortieErreur.text.trim().split("\n");
                cmd._signaler((l[l.length - 1] || "code " + code).slice(0, 200));
            } else {
                try {
                    const d = cmd._decoder(cmd._lignes.join("\n"));
                    cmd.erreur = "";
                    cmd.reussiLe = Date.now();
                    cmd.resultat(d);
                } catch (e) {
                    cmd._signaler("réponse illisible");
                }
            }
            if (cmd._encore && cmd.actif) Qt.callLater(cmd._demarrer);
        }
    }
    // Délai maximal
    Timer {
        id: garde
        interval: cmd.delai
        onTriggered: if (proc.running) { cmd._depasse = true; proc.running = false; }
    }
    // Cadence
    Timer {
        interval: Math.max(1000, cmd.intervalle)
        repeat: true
        running: !cmd.flux && cmd.intervalle > 0 && cmd.actif
        onTriggered: cmd.lancer()
    }
    onActifChanged: if (actif && auDemarrage && !flux) lancer()
    Component.onCompleted: if (actif && auDemarrage && !flux) lancer()
}
