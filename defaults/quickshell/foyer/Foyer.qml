// Géré par Foyer. Chemins communs de l'interface.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property string dossier: Quickshell.env("HOME") + "/.local/share/foyer"
    // Lancer une application (bin/foyer-lancer : uwsm-app, sinon uwsm app)
    readonly property string lanceur: dossier + "/bin/foyer-lancer"

    // Fonds d'écran animés : GIF (awww) et vidéos (mpvpaper). L'interface ne lit
    // pas les vidéos : leur vignette est faite par « foyer-reglages images »
    // dans le cache (nom de la vidéo + .jpg).
    function fondVideo(chemin) {
        return /\.(mp4|webm|mkv|mov)$/i.test(String(chemin));
    }
    function fondAnime(chemin) {
        return fondVideo(chemin) || /\.gif$/i.test(String(chemin));
    }
    function vignetteFond(chemin) {
        if (!fondVideo(chemin))
            return "file://" + chemin;
        const cache = Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache");
        return "file://" + cache + "/foyer/vignettes/" + String(chemin).split("/").pop() + ".jpg";
    }
}
