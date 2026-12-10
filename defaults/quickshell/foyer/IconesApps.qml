// Géré par Foyer. Chemin de l'icône d'une application.
// Quickshell.iconPath passe par le cache d'icônes de Qt, fait au démarrage du
// hub : une application installée ensuite (Logithèque, Flatpak, pacman) restait
// sans icône jusqu'au redémarrage du hub. Quand Qt ne trouve rien, on cherche
// donc le fichier nous-mêmes dans les dossiers « hicolor » (le thème de secours
// où les applications déposent leur icône) et dans /usr/share/pixmaps.
// Résultats gardés en mémoire ; les échecs sont oubliés quand la liste des
// applications change (une installation vient d'avoir lieu).
// Lecture de fichiers locaux : QML_XHR_ALLOW_FILE_READ=1 (posé par foyer-hub).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: icones

    readonly property string home: Quickshell.env("HOME") || ""
    readonly property var bases: [
        home + "/.local/share/flatpak/exports/share/icons/hicolor",
        "/var/lib/flatpak/exports/share/icons/hicolor",
        home + "/.local/share/icons/hicolor",
        "/usr/share/icons/hicolor"
    ]
    readonly property var tailles: [
        "scalable/apps/%1.svg", "512x512/apps/%1.png", "256x256/apps/%1.png",
        "1024x1024/apps/%1.png", "192x192/apps/%1.png", "128x128/apps/%1.png",
        "96x96/apps/%1.png", "64x64/apps/%1.png", "48x48/apps/%1.png", "32x32/apps/%1.png"
    ]
    // nom -> { n: nombre d'applications au moment de la recherche, v: chemin }
    // (modifié sur place, sans notification : pas de boucle de liaisons)
    property var memo: ({})
    // Une installation ajoute une entrée : on réessaie les icônes introuvables.
    readonly property int nbApplis: DesktopEntries.applications.values.length

    function existe(chemin) {
        try {
            const x = new XMLHttpRequest();
            x.open("GET", "file://" + chemin, false);
            x.send();
            return x.status === 200 || (x.status === 0 && x.responseText.length > 0);
        } catch (e) {
            return false;
        }
    }

    function cherche(nom) {
        for (const b of bases)
            for (const t of tailles) {
                const f = b + "/" + t.arg(nom);
                if (existe(f))
                    return "file://" + f;
            }
        for (const ext of [".svg", ".png"])
            if (existe("/usr/share/pixmaps/" + nom + ext))
                return "file:///usr/share/pixmaps/" + nom + ext;
        return "";
    }

    // Chaîne vide si l'icône n'existe nulle part.
    function chemin(nom) {
        if (!nom) return "";
        if (nom.startsWith("/")) return "file://" + nom;
        const qt = Quickshell.iconPath(nom, true);
        if (qt) return qt;
        const n = nbApplis;         // dépendance : relit après une installation
        const m = memo[nom];
        if (m && (m.v || m.n === n))
            return m.v;
        const v = /^[\w.+-]+$/.test(nom) ? cherche(nom) : "";
        memo[nom] = { n: n, v: v };
        return v;
    }
}
