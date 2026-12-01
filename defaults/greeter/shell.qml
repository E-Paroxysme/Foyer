// Géré par Foyer. Écran de connexion (greeter greetd), style Atelier.
// Lancé par /usr/local/bin/foyer-greeter dans le compositeur « cage » :
//   cage -s -- qs -p /usr/share/foyer/greeter
// En cas d'échec répété, foyer-greeter bascule sur tuigreet (écran texte).
// Revenir à la connexion en console : foyer connexion console
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

ShellRoot {
    id: racine

    // Couleurs du thème Atelier (le greeter ne lit pas la configuration de l'utilisateur)
    readonly property color fond: "#d9d6cf"
    readonly property color coque: "#eeece7"
    readonly property color module: "#f4f2ee"
    readonly property color moduleBord: "#d3cec4"
    readonly property color creux: "#e2dfd8"
    readonly property color encre: "#1c1c1a"
    readonly property color etiquette: "#6b6760"
    readonly property color accent: "#ff5a1f"
    readonly property color sombre: "#2b2a28"
    readonly property color afficheur: "#f2b705"
    readonly property color encreAfficheur: "#2e2000"
    readonly property string mono: "Geist Mono"
    readonly property string police: "Geist"
    // Langue : FOYER_LANGUE, posée par foyer-greeter d'après le compte (fr ou en)
    readonly property bool anglais: Quickshell.env("FOYER_LANGUE") === "en"
    function tr(fr, en) {
        return anglais ? en : fr;
    }
    readonly property string afficheurPolice: "VT323"

    property string utilisateur: ""
    property string nomComplet: ""
    property string message: ""
    property bool erreur: false
    property bool occupe: false
    property bool choisirUtilisateur: false
    property date maintenant: new Date()

    // Compte proposé par défaut (écrit par Foyer à l'activation)
    FileView {
        path: "/usr/share/foyer/greeter/utilisateur"
        onLoaded: {
            const l = text().trim().split("\n");
            racine.utilisateur = l[0] || "";
            racine.nomComplet = l[1] || l[0] || "";
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: racine.maintenant = new Date()
    }

    function connecter() {
        if (occupe || utilisateur === "")
            return;
        occupe = true;
        erreur = false;
        message = racine.tr("VÉRIFICATION…", "CHECKING…");
        Greetd.createSession(utilisateur);
    }

    Connections {
        target: Greetd
        function onAuthMessage(texte, estErreur, reponseAttendue, echo) {
            if (reponseAttendue) {
                Greetd.respond(champ.text);
            } else if (estErreur) {
                racine.message = texte.toUpperCase();
                racine.erreur = true;
            }
        }
        function onAuthFailure(texte) {
            racine.occupe = false;
            racine.erreur = true;
            racine.message = racine.tr("MOT DE PASSE INCORRECT", "WRONG PASSWORD");
            champ.text = "";
            secousse.restart();
            champ.forceActiveFocus();
        }
        function onReadyToLaunch() {
            racine.message = racine.tr("OUVERTURE DE LA SESSION…", "STARTING YOUR SESSION…");
            // Lancement direct, comme depuis une console. (L'essai avec la sortie de
            // uwsm envoyée dans /dev/null via sh -c renvoyait à l'écran de connexion.)
            // UWSM_SILENT_START=1 : uwsm n'écrit plus ses messages d'information sur
            // l'écran noir entre la connexion et le bureau (les avertissements restent).
            Greetd.launch(["uwsm", "start", "hyprland-uwsm.desktop"], ["UWSM_SILENT_START=1"]);
        }
        function onError(texte) {
            racine.occupe = false;
            racine.erreur = true;
            racine.message = racine.tr("ERREUR : ", "ERROR: ") + String(texte).toUpperCase();
        }
    }

    component Touche: Rectangle {
        id: t
        property string texte
        property bool sombre: false
        property bool accent: false
        signal clic
        implicitWidth: Math.max(110, lib.implicitWidth + 36)
        implicitHeight: 44
        radius: 10
        color: zt.pressed ? Qt.darker(base, 1.06) : base
        readonly property color base: accent ? racine.accent : (sombre ? racine.sombre : racine.module)
        border.width: 1
        border.color: accent ? "#d94612" : (sombre ? "#1a1918" : racine.moduleBord)
        Rectangle {
            z: -1
            anchors.fill: parent
            anchors.topMargin: zt.pressed ? 1 : 3
            anchors.bottomMargin: -3
            radius: parent.radius
            color: Qt.rgba(0, 0, 0, 0.14)
        }
        transform: Translate { y: zt.pressed ? 2 : 0 }
        Text {
            id: lib
            anchors.centerIn: parent
            text: t.texte
            color: t.sombre ? "#f2f0ea" : racine.encre
            font.family: racine.mono
            font.pixelSize: 12
            font.weight: Font.DemiBold
            font.letterSpacing: 1.5
        }
        MouseArea {
            id: zt
            anchors.fill: parent
            onClicked: t.clic()
        }
    }

    FloatingWindow {
        id: fenetre
        visible: true
        color: racine.fond

        // Grille de points discrète, comme le fond d'écran Atelier
        Canvas {
            anchors.fill: parent
            onPaint: {
                const c = getContext("2d");
                c.fillStyle = "#ccc8c0";
                for (let x = 24; x < width; x += 32)
                    for (let y = 24; y < height; y += 32)
                        c.fillRect(x, y, 2, 2);
            }
        }

        // Horloge
        ColumnLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(30, parent.height * 0.12)
            spacing: 2
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(racine.maintenant, "HH:mm")
                color: racine.encre
                font.family: racine.mono
                font.pixelSize: Math.min(110, fenetre.height * 0.14)
                font.weight: Font.Medium
                font.letterSpacing: -4
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.locale(racine.anglais ? "en_GB" : "fr_FR").toString(racine.maintenant, "dddd d MMMM").toUpperCase()
                color: racine.etiquette
                font.family: racine.mono
                font.pixelSize: 13
                font.letterSpacing: 3
            }
        }

        // Module de connexion
        Rectangle {
            id: carte
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: fenetre.height * 0.08
            width: 400
            height: colonne.implicitHeight + 48
            radius: 22
            color: racine.coque
            border.width: 1
            border.color: racine.moduleBord
            transform: Translate { id: decalage; x: 0 }

            SequentialAnimation {
                id: secousse
                NumberAnimation { target: decalage; property: "x"; to: -10; duration: 50 }
                NumberAnimation { target: decalage; property: "x"; to: 10; duration: 70 }
                NumberAnimation { target: decalage; property: "x"; to: -6; duration: 60 }
                NumberAnimation { target: decalage; property: "x"; to: 0; duration: 50 }
            }

            ColumnLayout {
                id: colonne
                x: 24
                y: 24
                width: parent.width - 48
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Rectangle {
                        Layout.preferredWidth: 8
                        Layout.preferredHeight: 8
                        radius: 4
                        color: racine.occupe ? racine.afficheur : (racine.erreur ? "#e23d1e" : racine.accent)
                    }
                    Text {
                        text: "FOYER"
                        color: racine.encre
                        font.family: racine.mono
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        font.letterSpacing: 3
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: racine.tr("CONNEXION", "SIGN IN")
                        color: racine.etiquette
                        font.family: racine.mono
                        font.pixelSize: 10
                        font.letterSpacing: 2
                    }
                }

                // Afficheur jaune : nom du compte, ou message
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 64
                    radius: 8
                    color: racine.afficheur
                    border.width: 1
                    border.color: Qt.darker(racine.afficheur, 1.25)
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: -4
                        Text {
                            Layout.fillWidth: true
                            text: racine.choisirUtilisateur ? racine.tr("NOM DU COMPTE :", "ACCOUNT NAME:") : (racine.nomComplet || racine.utilisateur || "—").toUpperCase()
                            color: racine.encreAfficheur
                            font.family: racine.afficheurPolice
                            font.pixelSize: 30
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: racine.message || (racine.choisirUtilisateur ? racine.tr("PUIS ENTRÉE", "THEN ENTER") : racine.tr("MOT DE PASSE PUIS ENTRÉE", "PASSWORD THEN ENTER"))
                            color: racine.encreAfficheur
                            opacity: 0.75
                            font.family: racine.afficheurPolice
                            font.pixelSize: 20
                            elide: Text.ElideRight
                        }
                    }
                }

                // Champ (creux) : nom du compte ou mot de passe
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 48
                    radius: 10
                    color: racine.creux
                    border.width: champ.activeFocus ? 1.5 : 1
                    border.color: champ.activeFocus ? racine.accent : racine.moduleBord
                    TextInput {
                        id: champ
                        objectName: "champ"
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: racine.choisirUtilisateur ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "●"
                        color: racine.encre
                        font.family: racine.mono
                        font.pixelSize: 16
                        font.letterSpacing: racine.choisirUtilisateur ? 0 : 4
                        focus: true
                        enabled: !racine.occupe
                        Component.onCompleted: forceActiveFocus()
                        onAccepted: {
                            if (racine.choisirUtilisateur) {
                                if (text.trim() === "")
                                    return;
                                racine.utilisateur = text.trim();
                                racine.nomComplet = text.trim();
                                racine.choisirUtilisateur = false;
                                text = "";
                            } else {
                                racine.connecter();
                            }
                        }
                        Keys.onEscapePressed: {
                            text = "";
                            racine.message = "";
                            racine.erreur = false;
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Touche {
                        texte: racine.choisirUtilisateur ? racine.tr("ANNULER", "CANCEL") : racine.tr("AUTRE COMPTE", "OTHER ACCOUNT")
                        onClic: {
                            racine.choisirUtilisateur = !racine.choisirUtilisateur;
                            champ.text = "";
                            racine.message = "";
                            champ.forceActiveFocus();
                        }
                    }
                    Item { Layout.fillWidth: true }
                    Touche {
                        texte: racine.tr("ENTRER ▶", "ENTER ▶")
                        accent: true
                        onClic: champ.accepted()
                    }
                }
            }
        }

        // Enchaînement depuis l'écran de démarrage : effet « téléviseur »
        // (fichier Allumage.qml copié à côté de ce fichier)
        Allumage {
            anchors.fill: parent
            z: 100
            accent: racine.accent
            fond: racine.fond
            onTermine: champ.forceActiveFocus()
            Component.onCompleted: jouer()
        }

        // Bas d'écran : veille, redémarrer, éteindre
        RowLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 28
            spacing: 10
            Touche { texte: racine.tr("VEILLE", "SLEEP"); onClic: Quickshell.execDetached(["systemctl", "suspend"]) }
            Touche { texte: racine.tr("REDÉMARRER", "RESTART"); onClic: Quickshell.execDetached(["systemctl", "reboot"]) }
            Touche { texte: racine.tr("ÉTEINDRE", "SHUT DOWN"); sombre: true; onClic: Quickshell.execDetached(["systemctl", "poweroff"]) }
        }
    }
}
