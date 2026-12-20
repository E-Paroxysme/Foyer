// Géré par Foyer. Réglages › Fond d'écran et ambiance. Les données et les actions sont dans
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
}
