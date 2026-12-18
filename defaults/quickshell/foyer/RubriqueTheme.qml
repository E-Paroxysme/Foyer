// Géré par Foyer. Réglages › Thème. Les données et les actions sont dans
// Reglages.qml (propriété « reglages ») ; ce fichier ne fait que l'affichage.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "Disposition.js" as Disposition
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "Icones.js" as Icones

ColumnLayout {
    required property var reglages
    id: colTheme
    spacing: 12
    readonly property var liste: reglages.etat.theme ? reglages.etat.theme.liste : []
    readonly property string base: reglages.etat.theme ? reglages.etat.theme.base : "braise"
    readonly property bool fondAuto: reglages.etat.theme ? reglages.etat.theme.fondAuto === true : true
    readonly property string styleFond: reglages.etat.theme ? (reglages.etat.theme.couleursFond || "non") : "non"
    readonly property bool depuisFond: !fondAuto && styleFond !== "non"
    // Ambiances (bin/foyer-ambiance) : tout un bureau d'un coup — thème, fond,
    // sons, disposition, éléments sur mesure (barre…), effets d'Hyprland.
    readonly property string outilAmbiance: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-ambiance"
    property var ambiances: []
    Commande {
        id: lectureAmbiances
        nom: "ambiances"
        commande: [colTheme.outilAmbiance, "liste"]
        auDemarrage: true
        onResultat: d => colTheme.ambiances = d && d.length !== undefined ? Array.from(d) : []   // (liste reçue par un signal : pas toujours un Array JS)
    }
    Timer {
        id: relire
        interval: 1500
        onTriggered: { lectureAmbiances.lancer(); reglages.lireEtat(); }
    }
    function ambiance(args) {
        Quickshell.execDetached([outilAmbiance].concat(args));
        relire.restart();
    }
    Carte {
        Layout.fillWidth: true
        Etiquette { texte: Langue.t("Ambiance") }
        Flow {
            id: grilleAmb
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: colTheme.ambiances
                delegate: Rectangle {
                    id: carteAmb
                    required property var modelData
                    width: Math.floor((grilleAmb.width - 3 * grilleAmb.spacing) / 4)
                    height: 92
                    radius: 14
                    color: modelData.panneau || Theme.carte
                    clip: true
                    border.width: modelData.active ? 2 : 1
                    border.color: modelData.active ? Theme.accent : Theme.trait
                    Image {
                        anchors.fill: parent
                        anchors.margins: carteAmb.border.width
                        visible: carteAmb.modelData.apercu !== ""
                        source: carteAmb.modelData.apercu ? "file://" + carteAmb.modelData.apercu : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 320
                        asynchronous: true
                    }
                    // Sans aperçu : la couleur d'accent sur le panneau du thème
                    Rectangle {
                        visible: carteAmb.modelData.apercu === ""
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -10
                        width: 22; height: 22; radius: 11
                        color: carteAmb.modelData.accent || Theme.accent
                    }
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: carteAmb.border.width }
                        height: 26
                        color: Theme.panneau
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.right: codeAmb.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: carteAmb.modelData.nom
                            elide: Text.ElideRight
                            color: Theme.texte
                            font.family: Theme.police
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                        // Ambiance avec du code (éléments, effets) : icône ; barrée si pas encore autorisé
                        Icone {
                            id: codeAmb
                            visible: carteAmb.modelData.code
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            trace: carteAmb.modelData.autorisee ? "M8 8l-4 4 4 4 M16 8l4 4-4 4" : "M8 8l-4 4 4 4 M16 8l4 4-4 4 M5 19L19 5"
                            taille: 14
                            couleur: carteAmb.modelData.autorisee ? Theme.discret : Theme.alerte
                        }
                    }
                    MouseArea {
                        id: zoneAmb
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: colTheme.ambiance(["appliquer", carteAmb.modelData.id])
                    }
                    InfoBulle {
                        visible: zoneAmb.containsMouse && text !== ""
                        text: carteAmb.modelData.description || ""
                    }
                }
            }
        }
        // Ambiance installée dont le code attend ton accord
        Repeater {
            model: colTheme.ambiances.filter(a => a.active && a.code && !a.autorisee)
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.fillWidth: true
                    text: Langue.t("Cette ambiance apporte du code (éléments, effets) : il ne s'exécute qu'avec ton accord.")
                    wrapMode: Text.WordWrap
                    color: Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 12
                }
                Bouton { texte: Langue.t("Autoriser"); onClic: colTheme.ambiance(["autoriser", parent.modelData.id]) }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            ChampWeb {
                id: nomAmbiance
                Layout.fillWidth: true
                indication: Langue.t("Nom de l'ambiance")
                onAccepted: if (text.trim() !== "") enregistrerAmb.clic()
            }
            Bouton {
                id: enregistrerAmb
                texte: Langue.t("Garder ce bureau")
                onClic: {
                    if (nomAmbiance.text.trim() === "")
                        return;
                    colTheme.ambiance(["enregistrer", nomAmbiance.text.trim()]);
                    nomAmbiance.text = "";
                }
            }
        }
    }
    // Fond d'écran : l'image, son choix, et les couleurs qu'on en tire.
    Carte {
        Layout.fillWidth: true
        Etiquette { texte: Langue.t("Fond d'écran") }
        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Rectangle {
                id: apercuFond
                implicitWidth: 176
                implicitHeight: 99
                radius: 4
                color: Theme.carte
                border.width: 1
                border.color: Theme.trait
                // Relu à chaque mise à jour de l'état (nouveau fond appliqué).
                property int tour: 0
                Connections {
                    target: reglages
                    function onEtatChanged() { apercuFond.tour++; }
                }
                Image {
                    anchors.fill: parent
                    anchors.margins: 1
                    // Pas encore de fond (première installation) : pas d'aperçu
                    source: reglages.etat.theme && reglages.etat.theme.fondExiste
                            ? "file://" + Quickshell.env("HOME") + "/.config/foyer/fond.jpg?" + apercuFond.tour : ""
                    cache: false
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 352
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Bouton {
                        texte: Langue.t("Changer…")
                        plein: true
                        onClic: { reglages.choixImage = "fond"; reglages.lireImages(); }
                    }
                    Bouton {
                        texte: Langue.t("Ouvrir le dossier")
                        onClic: Quickshell.execDetached([reglages.outil, "dossier-fonds"])
                    }
                    Bouton {
                        visible: !colTheme.fondAuto
                        texte: Langue.t("Aux couleurs du thème")
                        onClic: reglages.agir(["fond", "theme"], () => reglages.lireEtat())
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: Langue.t("Carrousel : Super + Ctrl + Espace")
                    color: Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }
        }
        // Couleurs du fond d'écran : la teinte vient de l'image, les clartés du
        // rôle de chaque couleur (contraste vérifié, bin/foyer-palette).
        LigneSegments {
            titre: Langue.t("Couleurs du bureau")
            aide: colTheme.fondAuto ? Langue.t("Avec ton propre fond d'écran (bouton Changer)")
                                    : (colTheme.depuisFond ? Langue.t("Teinte tirée du fond d'écran, contrastes vérifiés") : "")
            choix: colTheme.fondAuto ? [{ nom: Langue.t("Du thème"), valeur: "non" }]
                                     : [{ nom: Langue.t("Du thème"), valeur: "non" }, { nom: Langue.t("Du fond d'écran"), valeur: "fond" }]
            valeur: colTheme.depuisFond ? "fond" : "non"
            onChoisi: v => reglages.changerTheme(["couleursFond=" + (v === "fond" ? "fidele" : "null")])
        }
        LigneSegments {
            visible: colTheme.depuisFond
            titre: Langue.t("Style")
            aide: Langue.t("Expressif teinte aussi les boutons, les cartes et l'afficheur")
            choix: [{ nom: Langue.t("Sobre"), valeur: "sobre" }, { nom: Langue.t("Fidèle"), valeur: "fidele" }, { nom: Langue.t("Expressif"), valeur: "expressif" }]
            valeur: colTheme.styleFond
            onChoisi: v => reglages.changerTheme(["couleursFond=" + v])
        }
    }
    Carte {
        Layout.fillWidth: true
        Etiquette { texte: Langue.t("Thème") }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: colTheme.liste
                delegate: Rectangle {
                    id: carteTheme
                    required property var modelData
                    readonly property bool pris: modelData.id === colTheme.base
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: 76
                    radius: 14
                    color: pris ? Theme.voile(0.08) : "transparent"
                    border.width: pris ? 2 : 1
                    border.color: pris ? modelData.accent : Theme.trait
                    Column {
                        anchors.centerIn: parent
                        spacing: 8
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 34; height: 34; radius: 17
                            color: carteTheme.modelData.panneau
                            border.width: 1
                            border.color: Theme.voile(0.12)
                            Rectangle { anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: carteTheme.modelData.accent }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: carteTheme.modelData.nom
                            color: Theme.texte; font.family: Theme.police; font.pixelSize: 12; font.weight: Font.Medium
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: reglages.changerTheme(["base=" + carteTheme.modelData.id])
                    }
                }
            }
        }
        Etiquette { visible: !colTheme.depuisFond; texte: Langue.t("Couleur d'accent"); Layout.topMargin: 4 }
        Row {
            visible: !colTheme.depuisFond
            spacing: 8
            Repeater {
                model: {
                    const a = String(Theme.v("couleurs.accent", "#e8875a"));
                    const t = (colTheme.liste || []).find(x => x.id === colTheme.base);
                    const ref = t ? t.accent : a;
                    const melange = (h, c, k) => {
                        const n = parseInt(h.slice(1), 16), m = parseInt(c.slice(1), 16);
                        const f = (s) => Math.round(((n >> s) & 255) * (1 - k) + ((m >> s) & 255) * k);
                        return "#" + [16, 8, 0].map(s => f(s).toString(16).padStart(2, "0")).join("");
                    };
                    return [ref, melange(ref, "#ffffff", 0.25), melange(ref, "#000000", 0.18), melange(ref, "#ffcc66", 0.35), melange(ref, "#ff5a7a", 0.3), melange(ref, "#5aa0ff", 0.3)];
                }
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool pris: String(Theme.accent).toLowerCase().slice(-6) === String(modelData).slice(-6)
                    width: 30; height: 30; radius: 15
                    color: modelData
                    border.width: pris ? 3 : 0
                    border.color: Theme.texte
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: reglages.changerTheme([parent.index === 0 ? "couleurs.accent=null" : "couleurs.accent=" + JSON.stringify(parent.modelData)])
                    }
                }
            }
        }
    }
    Carte {
        Layout.fillWidth: true
        Etiquette { texte: Langue.t("Apparence") }
        RowLayout {
            Layout.fillWidth: true
            Text { text: Langue.t("Transparence du panneau"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
            Text { text: Math.round((1 - Theme.v("transparence.panneau", 0.86)) * 100) + " %"; color: Theme.discret; font.family: Theme.police; font.pixelSize: 13 }
        }
        Curseur {
            Layout.fillWidth: true
            de: 0; a: 40
            valeur: Math.round((1 - Theme.v("transparence.panneau", 0.86)) * 100)
            onLache: v => reglages.changerTheme(["transparence.panneau=" + (1 - v / 100).toFixed(2)])
        }
        RowLayout {
            Layout.fillWidth: true
            Text { text: Langue.t("Arrondi"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
            Text { text: Theme.arrondiPanneau + Langue.t(" px"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 13 }
        }
        Curseur {
            Layout.fillWidth: true
            de: 8; a: 36
            valeur: Theme.arrondiPanneau
            onLache: v => {
                const k = v / 30;
                reglages.changerTheme(["arrondis.panneau=" + Math.round(v), "arrondis.carte=" + Math.round(20 * k), "arrondis.ligne=" + Math.round(12 * k), "arrondis.fenetre=" + Math.round(12 * k)]);
            }
        }
        LigneInter {
            titre: Langue.t("Animations")
            aide: Langue.t("Pastille, calendrier, transitions")
            actif: Theme.animations
            onBascule: v => reglages.changerTheme(["animations.actives=" + v])
        }
        LigneSegments {
            titre: Langue.t("Fenêtres des bureaux")
            aide: Langue.t("Mode par défaut ; chaque bureau se change dans le hub ou avec Super+T")
            choix: [{ nom: Langue.t("Tuiles"), valeur: "tuiles" }, { nom: Langue.t("Flottantes"), valeur: "flottant" }]
            valeur: reglages.modeBureaux
            onChoisi: v => {
                reglages.modeBureaux = v;
                Quickshell.execDetached([Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-bureaux", "defaut", v]);
            }
        }
        LigneInter {
            titre: Langue.t("Profil économe")
            aide: Langue.t("Moins d'effets, pour les ordinateurs modestes")
            actif: Theme.eco
            onBascule: v => reglages.changerTheme(["eco=" + (v ? 1 : 0)])
        }
    }
    Carte {
        Layout.fillWidth: true
        Etiquette { texte: Langue.t("Disposition du hub") }
        RowLayout {
            Layout.fillWidth: true
            spacing: 16
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 10
                LigneSegments {
                    titre: Langue.t("En-tête")
                    choix: [{ nom: Langue.t("Compacte"), valeur: "compacte" }, { nom: Langue.t("Ligne"), valeur: "ligne" }, { nom: Langue.t("Centrée"), valeur: "centree" }]
                    valeur: reglages.disposition.entete || "compacte"
                    onChoisi: v => reglages.changerDisposition("entete", v)
                }
                LigneSegments {
                    titre: Langue.t("Fenêtres")
                    choix: [{ nom: Langue.t("Titres"), valeur: "titres" }, { nom: Langue.t("Segments"), valeur: "segments" }, { nom: Langue.t("Badges"), valeur: "badges" }]
                    valeur: reglages.disposition.bureaux || "titres"
                    onChoisi: v => reglages.changerDisposition("bureaux", v)
                }
                LigneSegments {
                    titre: Langue.t("Égaliseur")
                    choix: [{ nom: Langue.t("Colonnes"), valeur: "colonnes" }, { nom: Langue.t("Aucun"), valeur: "aucun" }]
                    valeur: reglages.disposition.visualiseur || "colonnes"
                    onChoisi: v => reglages.changerDisposition("visualiseur", v)
                }
                LigneInter {
                    titre: Langue.t("Lecteur de musique")
                    aide: ""
                    actif: !reglages.disposition.widgets || reglages.disposition.widgets.musique !== false
                    onBascule: v => reglages.changerDisposition("widgets.musique", v ? 1 : 0)
                }
                LigneInter {
                    titre: Langue.t("Fenêtres ouvertes")
                    aide: ""
                    actif: !reglages.disposition.widgets || reglages.disposition.widgets.fenetres !== false
                    onBascule: v => reglages.changerDisposition("widgets.fenetres", v ? 1 : 0)
                }
                // Le reste (modules côte à côte, tailles, position) : mode édition
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    spacing: 10
                    Bouton {
                        texte: Langue.t("Modifier le hub…")
                        plein: true
                        onClic: Quickshell.execDetached(["qs", "-c", "foyer", "ipc", "call", "hub", "modifier"])
                    }
                    Text {
                        Layout.fillWidth: true
                        text: Langue.t("Glisser les modules, tailles, position (Super+Maj+E)")
                        wrapMode: Text.WordWrap
                        color: Theme.discret
                        font.family: Theme.police
                        font.pixelSize: 12
                    }
                }
            }
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                spacing: 6
                Etiquette { texte: Langue.t("Aperçu") }
                ApercuHub {
                    entete: reglages.disposition.entete || "compacte"
                    bureaux: reglages.disposition.bureaux || "titres"
                    egaliseur: (reglages.disposition.visualiseur || "colonnes") === "colonnes"
                    musique: !reglages.disposition.widgets || reglages.disposition.widgets.musique !== false
                    fenetres: !reglages.disposition.widgets || reglages.disposition.widgets.fenetres !== false
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Item { Layout.fillWidth: true }
        Bouton { texte: Langue.t("Revenir au thème d'origine"); onClic: reglages.changerTheme(["reinitialiser=1", "eco=0"]) }
    }
}
