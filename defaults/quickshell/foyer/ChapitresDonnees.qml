// Géré par Foyer. Données des nouveaux chapitres (bin/foyer-chapitres), partagées
// par le bibelot du bureau, le tableau des séries et le module du hub : réglages
// (~/.config/foyer/chapitres.json) et sorties, dernier lu, historique
// (~/.local/state/foyer/chapitres.json), relus dès qu'ils changent.
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: donnees
    readonly property string outil: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-chapitres"
    property var reglages: ({ actif: false, notifier: true, series: [] })
    property var etats: ({})         // clé → { lu, max, liste, sources }
    property var sorties: []
    property var historique: []
    property string erreur: ""
    property int verifie: 0          // heure (s) du dernier passage
    property int trouvees: 0         // nouveaux chapitres trouvés à ce passage
    property var introuvables: []    // séries que rien ne peut trouver (ni lien, ni accueil)
    property bool enCours: false     // « Vérifier maintenant » en attente de réponse
    // « Anciens » : derniers chapitres d'une série qu'on vient de suivre, montrés
    // pour vérifier si on les a lus, mais pas comptés comme nouveaux.
    readonly property int nouveaux: sorties.filter(s => !s.lu && !s.ancien).length
    // Nouveaux d'abord (du plus récent au plus ancien), puis les anciens, puis les lus
    readonly property var triees: sorties.filter(s => !s.lu && !s.ancien).concat(sorties.filter(s => !s.lu && s.ancien), sorties.filter(s => s.lu))

    // Même calcul que ident() de bin/foyer-chapitres
    function cle(nom) {
        return String(nom).toLowerCase().normalize("NFD").replace(/[^a-z0-9]+/g, "");
    }
    // Une ligne par série : dernier lu, dernier sorti (et où), combien à lire
    readonly property var lignes: Array.from(reglages.series || []).map(s => {
        const nom = typeof s === "string" ? s : s.nom, k = cle(nom), e = etats[k] || {}, liste = Array.from(e.liste || []);
        const lu = e.lu === undefined ? null : e.lu;
        const sources = Array.from((typeof s === "string" ? [] : s.sources) || []);
        for (const u of Object.keys(e.sources || {}))
            if (sources.indexOf(u) < 0)
                sources.push(u);
        return {
            nom: nom, cle: k, lu: lu, dernier: liste[0] || null, introuvable: introuvables.indexOf(k) >= 0,
            reste: lu === null ? 0 : liste.filter(c => c.num > lu).length,
            sources: sources.map(u => Object.assign({ url: u, erreur: "", dernier: null, fixe: typeof s !== "string" && Array.from(s.sources).indexOf(u) >= 0 }, (e.sources || {})[u] || {})),
            premier: liste[0] ? liste[0].source : ""
        };
    })

    // « Rien de neuf · vérifié à 10:50 », « 2 nouveaux · vérifié à 10:50 », « Vérification… »
    readonly property string heure: Qt.formatTime(new Date(verifie * 1000), "HH:mm")
    readonly property string etat: enCours ? Langue.t("Vérification…")
        : introuvables.length > 0 && sorties.length === 0
          ? introuvables.length + (introuvables.length > 1 ? Langue.t(" séries introuvables · clic droit") : Langue.t(" série introuvable · clic droit"))
        : verifie === 0 ? Langue.t("Pas encore vérifié")
        : trouvees > 0 ? trouvees + (trouvees > 1 ? Langue.t(" nouveaux") : Langue.t(" nouveau")) + Langue.t(" · vérifié à ") + heure
        : nouveaux === 0 ? Langue.t("Rien de neuf") + Langue.t(" · vérifié à ") + heure
        : Langue.t("Vérifié à ") + heure

    function action(args) {
        Quickshell.execDetached([outil].concat(args));
    }
    function verifier() {
        enCours = true;
        finAttente.restart();
        action(["verifier", "--maintenant"]);
    }
    property Timer finAttente: Timer { interval: 90000; onTriggered: donnees.enCours = false }
    function lire(id) {
        action(["lire", id]);
    }

    property FileView fichierReglages: FileView {
        path: Quickshell.env("HOME") + "/.config/foyer/chapitres.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                donnees.reglages = Object.assign({ actif: false, notifier: true, series: [] }, JSON.parse(text()));
            } catch (e) {}
        }
    }
    property FileView fichierDonnees: FileView {
        path: Quickshell.env("HOME") + "/.local/state/foyer/chapitres.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text());
                donnees.etats = d.series || {};
                donnees.sorties = d.sorties || [];
                donnees.historique = d.historique || [];
                donnees.erreur = d.erreur || "";
                if ((d.verifie || 0) !== donnees.verifie)
                    donnees.enCours = false;
                donnees.verifie = d.verifie || 0;
                donnees.trouvees = d.trouvees || 0;
                donnees.introuvables = d.introuvables || [];
            } catch (e) {}
        }
    }
}
