// Géré par Foyer. Point d'entrée de l'interface Foyer (Quickshell).
// Lancement : qs -c foyer        Ouvrir/fermer le hub : qs -c foyer ipc call hub basculer
//
// Chaque élément est chargé séparément : si l'un contient une erreur, les autres
// fonctionnent quand même. Le hub retombe alors sur sa version de secours, et
// les notifications sur mako.
import QtQuick
import QtQml
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    id: racine

    property var hub: null
    property var pastille: null
    property var securite: null
    property var apercu: null
    property var projecteur: null
    readonly property var bureau: Bureau   // bibelots posés (singleton)
    property var fonds: null        // carrousel des fonds : créé au premier appel

    function creer(fichier, siEchec) {
        const composant = Qt.createComponent(fichier);
        const fin = () => {
            if (composant.status === Component.Ready) {
                const objet = composant.createObject(racine);
                if (objet) {
                    siEchec(objet);
                    return;
                }
                console.warn("Foyer : impossible de créer " + fichier);
            } else {
                console.warn("Foyer : erreur dans " + fichier + " :\n" + composant.errorString());
            }
            siEchec(null);
        };
        if (composant.status === Component.Loading)
            composant.statusChanged.connect(() => {
                if (composant.status !== Component.Loading)
                    fin();
            });
        else
            fin();
    }

    Component.onCompleted: {
        creer("Hub.qml", objet => {
            if (objet) {
                racine.hub = objet;
                if (racine.pastille)
                    objet.pastille = racine.pastille;
            } else {
                creer("HubSecours.qml", secours => racine.hub = secours);
                Quickshell.execDetached(["notify-send", "Foyer", "Le hub principal n'a pas pu démarrer : version de secours. Détails : qs -c foyer"]);
            }
        });
        creer("Securite.qml", objet => racine.securite = objet);
        creer("Demarrage.qml", objet => {});
        creer("Apercu.qml", objet => racine.apercu = objet);
        creer("FenetresBureau.qml", () => {});
        creer("Projecteur.qml", objet => {
            racine.projecteur = objet;
            if (racine.pastille && objet)
                racine.pastille.projecteur = objet;
        });
        creer("Pastille.qml", objet => {
            if (objet) {
                racine.pastille = objet;
                if (racine.projecteur)
                    objet.projecteur = racine.projecteur;
                if (racine.hub && "pastille" in racine.hub)
                    racine.hub.pastille = objet;
            }
            else
                Quickshell.execDetached([Foyer.lanceur, "-s", "b", "--", "mako"]);
        });
    }

    // Carrousel des fonds d'écran (Super + Ctrl + Espace), créé au premier appel.
    function basculerFonds() {
        if (hub)
            hub.ouvert = false;
        if (fonds) {
            fonds.basculer();
            return;
        }
        creer("Fonds.qml", objet => {
            racine.fonds = objet;
            if (objet)
                objet.basculer();
        });
    }

    // Bouton « réduire » dessiné par l'application elle-même (LibreWolf, GTK…) :
    // Hyprland ne réduit pas, il signale seulement la demande. On envoie alors la
    // fenêtre sur le bureau caché des fenêtres réduites, comme le bouton des barres.
    // Bureaux en mode flottant (bin/foyer-bureaux) : une fenêtre qui s'ouvre sur
    // un tel bureau, ou y arrive, devient flottante ; en repartant vers un bureau
    // en tuiles, elle est rangée. Rien n'est lancé si aucun bureau n'est flottant.
    readonly property string outilBureaux: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-bureaux"
    property var modesBureaux: ({ defaut: "tuiles", modes: {} })
    readonly property bool unBureauFlottant: modesBureaux.defaut === "flottant"
        || Object.keys(modesBureaux.modes || {}).some(k => modesBureaux.modes[k] === "flottant")
    property bool dejaFlottant: false     // un bureau l'a été : il faut encore ranger en sortant
    onUnBureauFlottantChanged: if (unBureauFlottant) dejaFlottant = true
    FileView {
        path: Quickshell.env("HOME") + "/.config/foyer/bureaux.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text());
                racine.modesBureaux = { defaut: d.defaut || "tuiles", modes: d.modes || {} };
            } catch (e) {}
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if ((ev.name === "openwindow" || ev.name === "movewindowv2") && (racine.unBureauFlottant || racine.dejaFlottant)) {
                const adr = String(ev.data).split(",")[0];
                Quickshell.execDetached([racine.outilBureaux, "fenetre", adr]);
                return;
            }
            if (ev.name !== "minimized")
                return;
            const morceaux = String(ev.data).split(",");
            if (morceaux.length < 2 || morceaux[1] !== "1")
                return;
            const adresse = morceaux[0].startsWith("0x") ? morceaux[0] : "0x" + morceaux[0];
            Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.window.move({ workspace = \"special:reduites\", follow = false, window = \"address:" + adresse + "\" })"]);
        }
    }

    // --- Bibelots : posés sur le bureau, et de quoi les ranger (Bureau.qml) ------
    // Chargés par fichier : une erreur dans l'un n'empêche pas le hub de démarrer.
    property var ouvertes: ({})
    function montrer(fichier, voulu) {
        const deja = ouvertes[fichier];
        if (!voulu) {
            ouvertes[fichier] = null;
            if (deja)
                deja.destroy();
        } else if (!deja)
            creer(fichier, objet => {
                ouvertes[fichier] = objet;
                if (!objet)                     // fichier en erreur : le bureau revient
                    Bureau.ranger = Bureau.panneauChapitres = false;
            });
    }
    Connections {
        target: Bureau
        function onRangerChanged() { racine.montrer("RangerBureau.qml", Bureau.ranger); if (Bureau.ranger && racine.hub) racine.hub.ouvert = false; }
        function onPanneauChapitresChanged() { racine.montrer("PanneauChapitres.qml", Bureau.panneauChapitres); if (Bureau.panneauChapitres && racine.hub) racine.hub.ouvert = false; }
        function onOuvrirVue(nom) {
            if (!racine.hub) return;
            racine.hub.ouvert = true;
            if (nom === "calendrier" && racine.hub.ouvrirCalendrier) racine.hub.ouvrirCalendrier();
            else if (racine.hub.ouvrirVue) racine.hub.ouvrirVue(nom);
        }
    }

    // --- Éléments de l'ambiance active (foyer-ambiance) ---------------------------
    // Fichiers .qml apportés par l'ambiance (barre en haut, widgets…), copiés à
    // côté des types de Foyer. Chacun est chargé à part : s'il contient une
    // erreur, elle est notée (journal de qs) et le reste du bureau continue.
    property var elementsAmbiance: []
    FileView {
        path: Quickshell.env("HOME") + "/.local/state/foyer/ambiance/actif.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                racine.elementsAmbiance = JSON.parse(text()).elements || [];
            } catch (e) {
                racine.elementsAmbiance = [];
            }
        }
        onLoadFailed: racine.elementsAmbiance = []
    }
    property var objetsAmbiance: []
    onElementsAmbianceChanged: {
        objetsAmbiance.forEach(o => o.destroy());
        const l = objetsAmbiance = [];
        for (const f of Array.from(elementsAmbiance))
            creer(Bureau.adresse(f), objet => { if (objet) l.push(objet); });
    }

    // --- Raccourcis directs ------------------------------------------------------
    // Hyprland appelle ces raccourcis sans lancer de programme (hl.dsp.global,
    // defaults/hypr/raccourcis.lua) : « qs ipc call » démarrait un qs complet à
    // chaque appui, ~100 ms avant même que le hub ne commence à s'ouvrir.
    // Les mêmes actions restent joignables par IPC (scripts, foyer-mesure).
    // Hyprland envoie « enfoncé » pour un raccourci normal, mais seulement
    // « relâché » pour un raccourci au relâchement (Super seul) : on réagit au
    // premier des deux, et on ignore l'autre s'il suit de près (pas de double
    // bascule quand les deux arrivent).
    component Raccourci: GlobalShortcut {
        id: rc
        appid: "foyer"
        signal declenche
        property double dernier: 0
        function une() {
            const t = Date.now();
            if (t - dernier > 400)
                declenche();
            dernier = t;
        }
        onPressed: une()
        onReleased: une()
    }
    Raccourci {
        name: "hub"
        description: "Ouvrir ou fermer le hub"
        onDeclenche: ipcHub.basculer()
    }
    Raccourci {
        name: "caracteres"
        description: "Emojis et caractères"
        onDeclenche: ipcHub.caracteres()
    }
    Raccourci {
        name: "modifier"
        description: "Modifier le hub"
        onDeclenche: ipcHub.modifier()
    }
    Raccourci {
        name: "fenetres"
        description: "Vignettes des fenêtres"
        onDeclenche: ipcSysteme.fenetres()
    }
    Raccourci {
        name: "fonds"
        description: "Carrousel des fonds d'écran"
        onDeclenche: ipcSysteme.fonds()
    }
    Raccourci {
        name: "projection"
        description: "Écrans : dupliquer, étendre…"
        onDeclenche: ipcPastille.projection()
    }

    IpcHandler {
        id: ipcHub
        target: "hub"

        function basculer(): void {
            if (racine.hub)
                racine.hub.ouvert = !racine.hub.ouvert;
            if (racine.pastille)
                racine.pastille.historique = false;
        }
        function ouvrir(): void {
            if (racine.hub)
                racine.hub.ouvert = true;
        }
        // Super+V : historique du presse-papier
        function pressePapier(): void {
            if (racine.hub && typeof racine.hub.ouvrirVue === "function") {
                racine.hub.ouvert = true;
                racine.hub.ouvrirVue("pressepapier");
            }
        }
        function fermer(): void {
            if (racine.hub)
                racine.hub.ouvert = false;
        }
        // qs -c foyer ipc call hub reglages wifi
        function reglages(rubrique: string): void {
            if (racine.hub && racine.hub.ouvrirReglages) {
                racine.hub.ouvert = true;
                racine.hub.ouvrirReglages(rubrique);
            }
        }
        // Super+Maj+E : mode édition du hub
        function modifier(): void {
            if (racine.hub && racine.hub.modifier)
                racine.hub.modifier();
        }
        // Super+. : emojis et caractères spéciaux
        function caracteres(): void {
            if (racine.hub && racine.hub.ouvrirCaracteres) {
                racine.hub.ouvert = true;
                racine.hub.ouvrirCaracteres();
            }
        }
        // qs -c foyer ipc call hub personnaliser
        function personnaliser(): void {
            if (racine.hub && racine.hub.ouvrirPersonnaliser) {
                racine.hub.ouvert = true;
                racine.hub.ouvrirPersonnaliser();
            }
        }
    }

    // Ctrl+Alt+Suppr, gestionnaire de tâches, vue des fenêtres (Super+W)
    // foyer mesure (bin/foyer-mesure) : le résultat arrive dans $XDG_RUNTIME_DIR/foyer/mesure.json
    IpcHandler {
        target: "mesure"

        function hub(): void {
            if (racine.hub && typeof racine.hub.mesurer === "function")
                racine.hub.mesurer();
        }
    }

    IpcHandler {
        id: ipcSysteme
        target: "systeme"

        function securite(): void {
            if (racine.hub)
                racine.hub.ouvert = false;
            if (racine.securite)
                racine.securite.montrer("menu");
        }
        function taches(): void {
            if (racine.hub)
                racine.hub.ouvert = false;
            if (racine.securite)
                racine.securite.montrer("taches");
        }
        // Ouvert depuis les vumètres du hub : « Retour » ramène au hub.
        function tachesDepuisHub(): void {
            if (racine.hub)
                racine.hub.ouvert = false;
            if (racine.securite)
                racine.securite.montrer("taches", "hub");
        }
        // Super + Ctrl + Espace : carrousel des fonds d'écran
        function fonds(): void {
            racine.basculerFonds();
        }
        // qs -c foyer ipc call systeme rangerBureau
        function rangerBureau(): void {
            Bureau.ranger = !Bureau.ranger;
        }
        function fenetres(): void {
            if (racine.hub)
                racine.hub.ouvert = false;
            if (racine.apercu)
                racine.apercu.basculer();
        }
    }

    IpcHandler {
        id: ipcPastille
        target: "pastille"

        function luminosite(): void {
            if (racine.pastille)
                racine.pastille.luminosite();
        }
        function historique(): void {
            if (racine.pastille)
                racine.pastille.basculerHistorique();
        }
        // Super+P : écran du PC, dupliquer, étendre, projecteur seul
        function projection(): void {
            if (racine.pastille)
                racine.pastille.projection();
        }
        // Super+Alt+R (écran entier) ou Super+Alt+Maj+R (zone) ; rappuyer arrête.
        function enregistrer(): void {
            if (racine.pastille)
                racine.pastille.enregistrer(false);
        }
        function enregistrerZone(): void {
            if (racine.pastille)
                racine.pastille.enregistrer(true);
        }
        function eveille(): void {
            if (racine.pastille)
                racine.pastille.eveille = !racine.pastille.eveille;
        }
        // Volume d'enceintes réseau (bin/foyer-sonos) : 0-100, coupé, nom du groupe
        function volumeExterne(volume: int, muet: bool, nom: string): void {
            if (racine.pastille)
                racine.pastille.montrerVolumeExterne(volume, muet, nom);
        }
    }
}
