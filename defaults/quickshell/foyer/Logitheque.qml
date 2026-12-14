// Géré par Foyer. Logithèque du hub : une sélection par catégories, et la
// recherche dans Flathub, les dépôts d'Arch et l'AUR. Installer, ouvrir,
// retirer d'un clic ; le mot de passe est demandé par la fenêtre du système.
// Travail fait par bin/foyer-logitheque.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: logi
    property bool actif: false
    property real hauteur: 560
    signal fermer
    implicitHeight: hauteur

    readonly property string outil: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-logitheque"
    property var catalogue: null
    property var resultats: []
    property string categorie: "tout"
    property bool cherche: false
    property string occupe: ""          // « source:id » de l'action en cours
    property string action: ""          // installer | retirer
    property string message: ""
    property var etats: ({})            // « source:id » -> installé (après une action)

    // Couleurs : celles d'Atelier en rétro, du thème sinon
    readonly property color cEncre: Theme.encreModule
    readonly property color cEtiquette: Theme.paleModule
    readonly property color cModule: Theme.fondModule
    readonly property color cBord: Theme.bordModule
    readonly property color cCreux: Theme.retro ? Theme.creux : Theme.voile(0.06)

    function ouvrir() {
        champ.text = "";
        message = "";
        lireCatalogue.lancer();
        champ.forceActiveFocus();
    }
    Keys.onEscapePressed: logi.fermer()

    function cle(a) { return a.source + ":" + a.id; }
    function installe(a) {
        const k = cle(a);
        return etats[k] !== undefined ? etats[k] : !!a.installe;
    }
    readonly property var liste: {
        if (champ.text.trim().length >= 2)
            return resultats;
        if (!catalogue)
            return [];
        return catalogue.applications.filter(a => categorie === "tout" || a.categorie === categorie);
    }

    Commande {
        id: lireCatalogue
        nom: "logithèque : catalogue"
        format: "texte"
        commande: [logi.outil, "catalogue"]
        onResultat: text => {
                try {
                    logi.catalogue = JSON.parse(text);
                } catch (e) {}
            }
    }
    Commande {
        id: chercheur
        nom: "logithèque : recherche"
        format: "texte"
        onResultat: text => {
                logi.cherche = false;
                try {
                    logi.resultats = JSON.parse(text);
                } catch (e) {
                    logi.resultats = [];
                }
            }
    }
    Timer {
        id: delai
        interval: 450
        onTriggered: {
            const q = champ.text.trim();
            if (q.length < 2)
                return;
            chercheur.commande = [logi.outil, "chercher"].concat(q.split(/\s+/));
            logi.cherche = true;
            chercheur.lancer();
        }
    }
    // Installations et retraits : confiés à foyer-taches (une unité systemd par
    // tâche). Ils continuent si le hub plante ou redémarre ; l'état affiché ici
    // est relu dans la liste des tâches, donc retrouvé au retour du hub.
    readonly property string outilTaches: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-taches"
    property var taches: []
    property var vues: ({})             // tâches finies dont le résultat est déjà affiché
    function idTache(verbe, a) { return "logitheque:" + verbe + ":" + cle(a); }
    Commande {
        id: lireTaches
        nom: "tâches"
        format: "texte"
        commande: [logi.outilTaches, "liste"]
        onResultat: text => {
                try { logi.taches = JSON.parse(text); } catch (e) { return; }
                logi.suivreTaches();
            }
    }
    Timer {
        // Relecture rapide pendant une tâche, sinon à l'ouverture seulement
        interval: 1500
        repeat: true
        running: logi.actif && logi.occupe !== ""
        onTriggered: lireTaches.lancer()
    }
    onActifChanged: if (actif) lireTaches.lancer()
    function suivreTaches() {
        let enCours = "", verbe = "";
        const e = Object.assign({}, etats), v = Object.assign({}, vues);
        let change = false;
        for (const t of taches) {
            const m = /^logitheque:(installer|retirer):(.+)$/.exec(t.id || "");
            if (!m) continue;
            if (t.etat === "en-attente" || t.etat === "en-cours") {
                if (enCours === "") { enCours = m[2]; verbe = m[1]; }
                continue;
            }
            const marque = t.id + "@" + (t.fin || 0);
            if (v[marque]) continue;
            v[marque] = true;
            change = true;
            // Résultat récent (moins de 10 min) : on l'affiche une fois
            if (Date.now() / 1000 - (t.fin || 0) > 600) continue;
            if (t.etat === "finie") {
                e[m[2]] = m[1] === "installer";
                message = m[1] === "installer" ? "« " + t.nom + Langue.t(" » est installé : il est dans les applications.") : "« " + t.nom + Langue.t(" » est retiré.");
            } else if (t.etat === "echec" || t.etat === "interrompue") {
                message = Langue.t("Échec : ") + (t.erreur || (t.etat === "interrompue" ? Langue.t("installation interrompue (extinction ?).") : Langue.t("mot de passe refusé ou réseau indisponible.")));
            }
        }
        if (change) { etats = e; vues = v; }
        occupe = enCours;
        action = verbe;
    }
    function lancer(verbe, a) {
        if (occupe !== "")
            return;
        action = verbe;
        occupe = cle(a);
        message = (verbe === "installer" ? Langue.t("Installation de « ") : Langue.t("Retrait de « ")) + a.nom + Langue.t(" »… (le mot de passe peut être demandé)");
        if (verbe === "installer" && a.compile === true)
            message = Langue.t("Compilation de « ") + a.nom + Langue.t(" » sur cette machine : souvent de 10 à 40 minutes, processeur à fond. Tu peux fermer ou redémarrer le hub, ça continue. Le mot de passe peut être demandé au début et à la fin.");
        Quickshell.execDetached([outilTaches, "lancer", "--id", idTache(verbe, a),
            "--titre", (verbe === "installer" ? Langue.t("Installer « ") : Langue.t("Retirer « ")) + a.nom + Langue.t(" »"),
            "--nom", a.nom,
            "--notifier", verbe === "installer" ? Langue.t("Application installée") : Langue.t("Application retirée"),
            "--", outil, verbe, a.source, a.id]);
    }

    // Clignotement des LED pendant une action
    property bool clignote: false
    Timer {
        interval: 260
        repeat: true
        running: logi.occupe !== "" && logi.actif
        onTriggered: logi.clignote = !logi.clignote
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        EnteteVue {
            Layout.fillWidth: true
            titre: Langue.t("LOGITHÈQUE")
            detail: Langue.t("FLATHUB · ARCH · AUR")
            couleurTitre: logi.cEncre
            couleurDetail: logi.cEtiquette
            onRetour: logi.fermer()
        }

        // Champ de recherche, en creux
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 46
            radius: 12
            color: logi.cCreux
            border.width: champ.activeFocus ? 1.5 : 1
            border.color: champ.activeFocus ? Theme.accent : logi.cBord
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 10
                Text {
                    text: "▸"
                    color: Theme.accentTexte
                    font.family: Theme.policeMono
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
                TextInput {
                    id: champ
                    Layout.fillWidth: true
                    color: logi.cEncre
                    font.family: Theme.police
                    font.pixelSize: 15
                    clip: true
                    onTextChanged: {
                        logi.resultats = [];
                        if (text.trim().length >= 2)
                            delai.restart();
                    }
                    Keys.onEscapePressed: {
                        if (text !== "")
                            text = "";
                        else
                            logi.fermer();
                    }
                    Text {
                        visible: !champ.text
                        text: Langue.t("CHERCHER UNE APPLICATION…")
                        color: logi.cEtiquette
                        font.family: Theme.policeMono
                        font.pixelSize: 12
                        font.letterSpacing: 1.5
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                Text {
                    visible: logi.cherche
                    text: Langue.t("RECHERCHE…")
                    color: logi.cEtiquette
                    font.family: Theme.policeMono
                    font.pixelSize: 10
                    font.letterSpacing: 1.5
                }
            }
        }

        // Catégories (cachées pendant une recherche)
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            visible: champ.text.trim().length < 2
            Repeater {
                model: [{ id: "tout", nom: Langue.t("TOUT") }].concat(logi.catalogue ? logi.catalogue.categories : [])
                delegate: Touche {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: 34
                    arrondi: 9
                    tailleTexte: 10
                    texte: Langue.t(modelData.nom)
                    led: true
                    allumee: logi.categorie === modelData.id
                    onClic: logi.categorie = modelData.id
                }
            }
        }

        ListView {
            id: vueListe
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 120
            clip: true
            spacing: 6
            model: logi.liste
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                id: ligne
                required property var modelData
                readonly property bool est: logi.installe(modelData)
                readonly property bool enCours: logi.occupe === logi.cle(modelData)
                readonly property string icone: IconesApps.chemin(modelData.id)
                width: ListView.view.width
                height: 62
                radius: 12
                color: logi.cModule
                border.width: 1
                border.color: logi.cBord

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        radius: 9
                        color: ligne.icone ? "transparent" : (ligne.est ? Theme.accent : logi.cCreux)
                        Image {
                            anchors.fill: parent
                            source: ligne.icone
                            visible: ligne.icone !== ""
                            sourceSize.width: 76
                            sourceSize.height: 76
                            smooth: true
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: ligne.icone === ""
                            text: (ligne.modelData.nom || "?").charAt(0).toUpperCase()
                            color: ligne.est ? "white" : logi.cEncre
                            font.family: Theme.policeMono
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        RowLayout {
                            spacing: 8
                            Text {
                                text: ligne.modelData.nom
                                color: logi.cEncre
                                font.family: Theme.police
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                                Layout.maximumWidth: 260
                            }
                            Rectangle {
                                implicitWidth: tag.implicitWidth + 10
                                implicitHeight: 16
                                radius: 4
                                color: ligne.modelData.source === "aur" ? Qt.rgba(Theme.accentTexte.r, Theme.accentTexte.g, Theme.accentTexte.b, 0.14) : logi.cCreux
                                Text {
                                    id: tag
                                    anchors.centerIn: parent
                                    text: ({ flathub: "FLATHUB", arch: "ARCH", aur: "AUR" })[ligne.modelData.source]
                                    color: ligne.modelData.source === "aur" ? Theme.accentTexte : logi.cEtiquette
                                    font.family: Theme.policeMono
                                    font.pixelSize: 8
                                    font.letterSpacing: 1
                                }
                            }
                            // Paquet AUR compilé sur la machine : prévenir que ce sera long.
                            Rectangle {
                                visible: ligne.modelData.compile === true
                                implicitWidth: tagCompile.implicitWidth + 10
                                implicitHeight: 16
                                radius: 4
                                color: Qt.rgba(Theme.accentTexte.r, Theme.accentTexte.g, Theme.accentTexte.b, 0.14)
                                Text {
                                    id: tagCompile
                                    anchors.centerIn: parent
                                    text: Langue.t("SE COMPILE · LONG")
                                    color: Theme.accentTexte
                                    font.family: Theme.policeMono
                                    font.pixelSize: 8
                                    font.letterSpacing: 1
                                }
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: Langue.t(ligne.modelData.description || "")
                            color: logi.cEtiquette
                            font.family: Theme.police
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }
                    Rectangle {
                        Layout.preferredWidth: 8
                        Layout.preferredHeight: 8
                        radius: 4
                        color: ligne.enCours ? (logi.clignote ? Theme.afficheur : Theme.ledEteinte) : (ligne.est ? Theme.ledVerte : Theme.ledEteinte)
                    }
                    Touche {
                        visible: ligne.est
                        implicitHeight: 34
                        arrondi: 9
                        tailleTexte: 10
                        texte: Langue.t("OUVRIR")
                        actif: logi.occupe === ""
                        onClic: {
                            Quickshell.execDetached([logi.outil, "ouvrir", ligne.modelData.source, ligne.modelData.id]);
                            logi.fermer();
                        }
                    }
                    Touche {
                        visible: ligne.est
                        implicitHeight: 34
                        arrondi: 9
                        tailleTexte: 10
                        sombre: true
                        texte: ligne.enCours ? "…" : Langue.t("RETIRER")
                        actif: logi.occupe === ""
                        onClic: logi.lancer("retirer", ligne.modelData)
                    }
                    Touche {
                        visible: !ligne.est
                        implicitHeight: 34
                        arrondi: 9
                        tailleTexte: 10
                        accent: true
                        texte: ligne.enCours ? (ligne.modelData.compile === true ? Langue.t("COMPILATION…") : Langue.t("INSTALLATION…")) : Langue.t("INSTALLER")
                        actif: logi.occupe === ""
                        onClic: logi.lancer("installer", ligne.modelData)
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: vueListe.count === 0
                text: logi.cherche ? Langue.t("RECHERCHE DANS FLATHUB, ARCH ET L'AUR…") : (champ.text.trim().length >= 2 ? Langue.t("AUCUN RÉSULTAT") : Langue.t("CHARGEMENT…"))
                color: logi.cEtiquette
                font.family: Theme.policeMono
                font.pixelSize: 11
                font.letterSpacing: 2
            }
        }

        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: logi.message || "FLATHUB : applications isolées, mises à jour par Foyer. AUR : paquets de la communauté, non vérifiés par Arch. Un fichier .AppImage s'ouvre d'un double-clic ; Gear Lever le range dans les applications."
            color: logi.message.startsWith(Langue.t("Échec")) ? Theme.accentTexte : logi.cEtiquette
            font.family: Theme.police
            font.pixelSize: 11
        }
    }
}
