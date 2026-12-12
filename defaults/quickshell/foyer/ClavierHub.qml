// Géré par Foyer. Navigation au clavier dans le hub : flèches, Entrée, Échap
// (tuiles, fenêtres, résultats, vues), et mode édition au clavier. Les touches
// arrivent par la barre de recherche (Hub.qml), qui appelle ces fonctions.
import QtQuick
import "Disposition.js" as Disposition

Item {
    id: clavier
    visible: false
    required property var hub
    property string choisiClavier: ""
    property bool tenuClavier: false
    function clavierEdition(sens, mods) {
        const liste = Disposition.ordre(hub.disp).filter(c => hub.modules[c] && hub.modules[c].visible);
        if (!liste.length)
            return true;
        if (choisiClavier === "" || liste.indexOf(choisiClavier) < 0) {
            choisiClavier = liste[0];
            tenuClavier = false;
            return true;
        }
        if (tenuClavier) {
            const t = hub.tailleDe(choisiClavier);
            if ((mods & Qt.ShiftModifier) && (sens === "g" || sens === "d"))
                hub.changerTaille(choisiClavier, t.h, t.l + (sens === "d" ? 1 : -1), true);
            else
                hub.appliquer(Disposition.deplacer(hub.disp, choisiClavier, sens), true);
            return true;
        }
        // Choisir : ←/→ dans l'ordre de lecture, ↑/↓ d'une ligne à l'autre
        const i = liste.indexOf(choisiClavier);
        if (sens === "g" || sens === "d") {
            choisiClavier = liste[Math.max(0, Math.min(liste.length - 1, i + (sens === "d" ? 1 : -1)))];
        } else {
            const r = hub.disp.rangees.findIndex(x => x.indexOf(choisiClavier) >= 0);
            for (let k = r + (sens === "b" ? 1 : -1); k >= 0 && k < hub.disp.rangees.length; k += (sens === "b" ? 1 : -1)) {
                const cible = hub.disp.rangees[k].find(c => liste.indexOf(c) >= 0);
                if (cible) {
                    choisiClavier = cible;
                    break;
                }
            }
        }
        const m = hub.modules[choisiClavier];
        if (m)
            hub.defileurItem.contentY = Math.max(0, Math.min(hub.defileurItem.contentHeight - hub.defileurItem.height, m.y + hub.zoneModulesItem.y - 60));
        return true;
    }
    function toucheEdition(event) {
        if (!hub.edition || choisiClavier === "")
            return false;
        const t = hub.tailleDe(choisiClavier);
        if (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal) {
            hub.changerTaille(choisiClavier, t.h + 1, t.l, true);
            return true;
        }
        if (event.key === Qt.Key_Minus) {
            hub.changerTaille(choisiClavier, t.h - 1, t.l, true);
            return true;
        }
        return false;
    }

    function bas() {
        if (hub.edition)
            return clavierEdition("b", 0);
        if (hub.enRecherche) {
            hub.selection = Math.min(hub.selection + 1, hub.resultats.length - 1);
            return;
        }
        const nT = hub.nbTuiles, nF = hub.afficherFenetres ? hub.fenetresVisibles.length : 0;
        if (nT + nF === 0)
            return;
        if (hub.curseur < 0) {
            hub.curseur = 0;
        } else if (hub.curseur < nT) {
            const ligne = Math.floor(hub.curseur / hub.colonnes);
            const derniere = Math.floor((nT - 1) / hub.colonnes);
            if (hub.curseur + hub.colonnes < nT) hub.curseur += hub.colonnes;
            else if (ligne < derniere) hub.curseur = nT - 1;
            else if (nF > 0) hub.curseur = nT;
        } else if (hub.curseur < nT + nF - 1) {
            hub.curseur++;
        }
    }

    function haut() {
        if (hub.edition)
            return clavierEdition("h", 0);
        if (hub.enRecherche) {
            hub.selection = Math.max(hub.selection - 1, 0);
            return;
        }
        const nT = hub.nbTuiles;
        if (hub.curseur < 0)
            return;
        if (hub.curseur > nT) hub.curseur--;
        else if (hub.curseur === nT) hub.curseur = nT - 1;
        else hub.curseur = hub.curseur - hub.colonnes >= 0 ? hub.curseur - hub.colonnes : -1;
    }

    function lateral(sens, mods) {
        if (hub.edition)
            return clavierEdition(sens < 0 ? "g" : "d", mods || 0);
        if (hub.vue === "calendrier") {
            hub.vueCalendrier.decaler(sens);
            return true;
        }
        if (hub.enRecherche || hub.curseur < 0 || hub.curseur >= hub.nbTuiles)
            return false;
        hub.curseur = Math.max(0, Math.min(hub.nbTuiles - 1, hub.curseur + sens));
        return true;
    }

    function valider() {
        if (hub.edition) {
            if (choisiClavier !== "")
                tenuClavier = !tenuClavier;
            return;
        }
        if (hub.enRecherche) {
            hub.activer(hub.resultats[hub.selection]);
        } else if (hub.curseur >= 0 && hub.curseur < hub.nbTuiles) {
            hub.lancerTuile(hub.tuiles[hub.curseur]);
            hub.ouvert = false;
        } else if (hub.curseur >= hub.nbTuiles) {
            const f = hub.fenetresVisibles[hub.curseur - hub.nbTuiles];
            if (f) {
                hub.montrerFenetre(f.fenetre);
                hub.ouvert = false;
            }
        }
    }

    function fermerChoix() {
        if (hub.edition) {
            if (choisiClavier !== "" && !Disposition.CATALOGUE[choisiClavier].fixe) {
                hub.retirerModule(choisiClavier);
                choisiClavier = "";
                tenuClavier = false;
            }
            return true;
        }
        if (hub.enRecherche || hub.curseur < hub.nbTuiles)
            return false;
        const f = hub.fenetresVisibles[hub.curseur - hub.nbTuiles];
        if (f)
            f.fenetre.close();
        return true;
    }

    function echap() {
        if (hub.bulleRapideItem.visible) {
            hub.bulleRapideItem.fermer();
            return;
        }
        if (hub.menuHubItem.visible) {
            hub.menuHubItem.visible = false;
            return;
        }
        if (hub.edition) {
            if (tenuClavier)
                tenuClavier = false;        // poser le module tenu
            else
                hub.actionEdition("terminer");
            return;
        }
        if (["applications", "mixeur", "radio", "calculatrice", "meteo", "logitheque", "pressepapier"].includes(hub.vue)) {
            hub.vue = "accueil";
            hub.rechercheItem.forceActiveFocus();
        }
        else if (hub.vue === "reglages")
            hub.vueReglages.retour();
        else if (hub.vue === "calendrier")
            hub.vue = "accueil";
        else
            hub.ouvert = false;
    }
}
