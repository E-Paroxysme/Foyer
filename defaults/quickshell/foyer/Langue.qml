// Géré par Foyer. Langue de l'interface : français (texte d'origine) ou anglais.
// Langue.t("Réglages") rend le texte dans la langue choisie ; le texte français
// sert de clé, les traductions sont dans defaults/langues/<code>.json.
// La langue est dans ~/.config/foyer/langue (« fr » ou « en ») ; sans ce fichier,
// celle du système (LANG). Changer le fichier change l'interface tout de suite.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: langue

    readonly property string home: Quickshell.env("HOME")
    readonly property string systeme: String(Quickshell.env("LANG") || "").toLowerCase().startsWith("fr") ? "fr" : "en"
    property string choisie: ""
    readonly property string code: choisie === "fr" || choisie === "en" ? choisie : systeme
    readonly property bool fr: code === "fr"
    // Pour les dates (Qt.locale) et les commandes (LC_TIME)
    readonly property string locale: fr ? "fr_FR" : "en_GB"
    property var dico: ({})

    // Initiales des jours, lundi en premier
    readonly property var initialesJours: fr ? ["L", "M", "M", "J", "V", "S", "D"] : ["M", "T", "W", "T", "F", "S", "S"]

    FileView {
        path: langue.home + "/.config/foyer/langue"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: langue.choisie = text().trim()
        onLoadFailed: langue.choisie = ""
    }
    FileView {
        path: langue.fr ? "" : langue.home + "/.local/share/foyer/defaults/langues/" + langue.code + ".json"
        printErrors: false
        onLoaded: {
            try {
                langue.dico = JSON.parse(text());
            } catch (e) {
                console.warn("traductions illisibles : " + e);
                langue.dico = {};
            }
        }
    }

    function t(s) {
        if (fr || s === undefined || s === null)
            return s;
        const r = dico[s];
        return r === undefined || r === "" ? s : r;
    }
}
