// Géré par Foyer. Le thème, lu depuis ~/.config/quickshell/foyer/theme.json
// (fichier produit par « foyer theme » : thème par défaut + tes réglages de
// ~/.config/foyer/theme.json). Toute l'interface prend ses couleurs ici.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: theme

    property var donnees: ({})
    property bool eco: false

    FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/foyer/theme.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                theme.donnees = JSON.parse(text());
            } catch (e) {
                console.warn("theme.json illisible, thème par défaut : " + e);
                theme.donnees = {};
            }
        }
    }

    // Profil « eco » (carte graphique ancienne) : moins d'effets et d'animations.
    FileView {
        path: Quickshell.env("HOME") + "/.config/foyer/profil-graphique"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: theme.eco = text().trim() === "eco"
    }

    function v(chemin, defaut) {
        let o = theme.donnees;
        for (const k of chemin.split(".")) {
            if (o !== null && typeof o === "object" && k in o)
                o = o[k];
            else
                return defaut;
        }
        return o;
    }

    function rgba(hex, a) {
        let h = String(hex || "#000000").replace("#", "");
        if (h.length === 3)
            h = h.split("").map(c => c + c).join("");
        const n = parseInt(h.slice(0, 6), 16) || 0;
        return Qt.rgba(((n >> 16) & 255) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255, a === undefined ? 1 : a);
    }

    // --- Mode et style -------------------------------------------------------
    // mode « clair » : fond clair, texte foncé (thème Atelier). style « retro » :
    // touches à LED, cassette, vumètres, afficheurs (maquettes S à X).
    readonly property bool clair: v("mode", "sombre") === "clair"
    readonly property bool retro: v("style", "") === "retro"
    // Voile : éclaircit sur fond sombre, assombrit sur fond clair. Cartes,
    // boutons et traits en sont faits ; le style « expressif » des couleurs du
    // fond le teinte (couleurs.voile) pour que les boutons prennent la teinte.
    readonly property var _voile: {
        const h = v("couleurs.voile", "");
        if (h === "")
            return clair ? Qt.rgba(0.11, 0.10, 0.09, 1) : Qt.rgba(1, 1, 1, 1);
        return rgba(h);
    }
    function voile(a) {
        return Qt.rgba(_voile.r, _voile.g, _voile.b, a);
    }
    // Fond d'une ligne ou d'une carte de liste : voile léger, ou plaque en Atelier
    function plaque(a) {
        return retro ? fondModule : voile(a);
    }

    // --- Couleurs ------------------------------------------------------------
    // Une couleur par RÔLE, pas par teinte. Aucun fichier QML n'écrit de couleur
    // en dur (tests/couleurs.py le vérifie) : changer de thème change tout.
    //   accent       surfaces et remplissages orange (touches allumées, jauges)
    //   accentTexte  tout texte ou lien de la couleur d'accent (lisible : ≥ 4,5:1)
    //   surAccent    texte posé SUR l'accent
    //   accentClair / accentFonce : seulement les extrémités des dégradés et les
    //                ombres des touches, jamais du texte (dans un thème clair,
    //                « Clair » peut être plus foncé que l'accent)
    //   alerte       rouge : erreur, fermer, zone rouge des cadrans, enregistrement
    readonly property color accent: rgba(v("couleurs.accent", "#e8875a"))
    readonly property color accentClair: rgba(v("couleurs.accentClair", "#f6c27f"))
    readonly property color accentFonce: rgba(v("couleurs.accentFonce", "#d9603b"))
    readonly property color accentTexte: rgba(v("couleurs.accentTexte", v("couleurs.accent", "#e8875a")))
    readonly property color alerte: rgba(v("couleurs.alerte", v("couleurs.danger", "#e05d5d")))
    readonly property color texte: rgba(v("couleurs.texte", "#f5f0eb"))
    readonly property color discret: rgba(v("couleurs.texte", "#f5f0eb"), v("transparence.discret", 0.64))
    readonly property color panneau: rgba(v("couleurs.panneau", "#1c1714"), eco ? v("transparence.panneauEco", 0.94) : v("transparence.panneau", 0.86))
    readonly property color carte: voile(v("transparence.carte", 0.06))
    readonly property color carteChoisie: voile(v("transparence.carteChoisie", 0.13))
    readonly property color trait: voile(v("transparence.trait", 0.10))
    readonly property color bouton: voile(0.10)
    readonly property color surAccent: rgba(v("couleurs.surAccent", "#1a1210"))
    readonly property color danger: alerte         // ancien nom, gardé pour les thèmes perso
    readonly property color succes: rgba(v("couleurs.succes", "#8fbf8a"))

    // --- Matières rétro (thème Atelier) ------------------------------------------
    readonly property color coque: rgba(v("retro.coque", v("couleurs.panneau", "#1c1714")))
    readonly property color module: rgba(v("retro.module", "#f4f2ee"))
    readonly property color moduleBord: rgba(v("retro.moduleBord", "#d3cec4"))
    readonly property color creux: rgba(v("retro.creux", "#e2dfd8"))
    readonly property color toucheHaut: rgba(v("retro.toucheHaut", "#fbfaf7"))
    readonly property color toucheBas: rgba(v("retro.toucheBas", "#efede8"))
    readonly property color toucheBord: rgba(v("retro.toucheBord", "#c4bfb5"))
    readonly property color toucheOmbre: rgba(v("retro.toucheOmbre", "#b9b4aa"))
    readonly property color toucheSombre: rgba(v("retro.toucheSombre", "#2b2a28"))
    readonly property color encre: rgba(v("retro.encre", "#1c1c1a"))
    readonly property color etiquette: rgba(v("retro.etiquette", "#6b6760"))
    readonly property color ledEteinte: rgba(v("retro.ledEteinte", "#cfcac0"))
    readonly property color afficheur: rgba(v("retro.afficheur", "#f2b705"))
    readonly property color encreAfficheur: rgba(v("retro.encreAfficheur", "#2e2000"))
    readonly property color cadran: rgba(v("retro.cadran", "#f6efd9"))
    readonly property color cadranBas: rgba(v("retro.cadranBas", "#efe6cc"))
    readonly property color zoneRouge: alerte      // ancien nom, gardé pour les thèmes perso
    // Touches et panneaux sombres de l'Atelier (bouton marche, tranche maître,
    // barre d'édition) : leur relief, et le texte posé dessus
    readonly property color toucheSombreHaut: rgba(v("retro.toucheSombreHaut", "#34332f"))
    readonly property color toucheSombreBas: rgba(v("retro.toucheSombreBas", "#262522"))
    readonly property color toucheSombreBord: rgba(v("retro.toucheSombreBord", "#1a1918"))
    readonly property color toucheSombreOmbre: rgba(v("retro.toucheSombreOmbre", "#121110"))
    readonly property color ledEteinteSombre: rgba(v("retro.ledEteinteSombre", "#4a4844"))
    readonly property color surSombre: rgba(v("retro.surSombre", "#f2f0ea"))           // texte sur sombre
    readonly property color paleSurSombre: rgba(v("retro.paleSurSombre", "#a9a49a"))   // texte secondaire sur sombre
    // Cadrans (vumètres, météo, radio) : traits et inscriptions
    readonly property color encreCadran: rgba(v("retro.encreCadran", "#3d3a34"))
    readonly property color etiquetteCadran: rgba(v("retro.etiquetteCadran", "#6b5a3a"))
    readonly property color paleCadran: rgba(v("retro.paleCadran", "#8a7a58"))
    // Papier (module notes de l'Atelier)
    readonly property color papier: rgba(v("retro.papier", "#fff6d6"))
    readonly property color ledVerte: rgba(v("retro.ledVerte", "#8fd16a"))
    readonly property color ledJaune: rgba(v("retro.ledJaune", "#f2b705"))
    readonly property color ecranLed: rgba(v("retro.ecranLed", "#1d1c19"))

    // --- Jetons « module » : la même chose dans les thèmes rétro et les autres ---
    // (au lieu d'écrire « Theme.retro ? Theme.encre : Theme.texte » partout)
    readonly property color encreModule: retro ? encre : texte          // texte principal d'un module
    readonly property color paleModule: retro ? etiquette : discret     // étiquettes, textes secondaires
    readonly property color fondModule: retro ? module : carte          // fond d'un module, d'une carte
    readonly property color fondCreux: retro ? creux : carte            // zone en creux (champs, cases)
    readonly property color bordModule: retro ? moduleBord : trait      // bord d'un module
    readonly property color bordTouche: retro ? toucheBord : trait      // bord d'une touche, d'une puce
    readonly property real arrondiModule: retro ? 16 : arrondiCarte
    readonly property string policeDonnees: retro ? policeMono : police // chiffres, valeurs

    // --- Police, formes, mouvement --------------------------------------------
    readonly property string police: v("police.interface", "Geist")
    readonly property string policeMono: v("police.mono", "GeistMono Nerd Font")
    readonly property string policeAfficheur: v("police.afficheur", "VT323")
    // Étiquettes façon façade d'appareil : mono en petites capitales.
    readonly property string policeEtiquette: retro ? policeMono : police
    readonly property int arrondiPanneau: v("arrondis.panneau", 30)
    readonly property int arrondiCarte: v("arrondis.carte", 20)
    readonly property int arrondiLigne: v("arrondis.ligne", 12)
    readonly property bool animations: v("animations.actives", true)
    readonly property int duree: !animations ? 0 : (eco ? Math.round(v("animations.duree", 380) * 0.6) : v("animations.duree", 380))

    // --- Logo (tracés SVG 24×24) ----------------------------------------------
    readonly property string logoTrace: v("logo.trace", "M12 2.5c.6 2.6 2.2 4.3 3.7 6 1.4 1.6 2.3 3.2 2.3 5.4A6 6 0 0 1 6 13.9c0-2.4 1.1-4.1 2.6-5.5.2 1.7 1 2.9 2.2 3.4-.5-3.4.2-6.3 1.2-9.3z")
    readonly property string logoCoeur: v("logo.coeur", "")
}
