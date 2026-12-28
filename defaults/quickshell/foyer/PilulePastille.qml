// Géré par Foyer. La pilule : notifications, volume, luminosité, batterie, projection, outils. Logique et données : Pastille.qml (propriété « pastille »).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Rectangle {
    required property var pastille
    // Largeur des témoins (micro, caméra…) : Pastille.qml calcule la taille de la pilule
    readonly property real largeurTemoins: rangTemoins.implicitWidth
    id: pilule
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 10
    width: pastille.taille.width
    height: pastille.taille.height
    radius: Math.min(height / 2, 32)
    // Hauteur de la notification dépliée (texte entier, boutons, réponse)
    readonly property real hauteurDepliee: colonneDepliee.implicitHeight + 28
    opacity: pastille.active ? 1 : 0
    scale: pastille.active ? 1 : 0.6
    transformOrigin: Item.Bottom
    visible: opacity > 0
    Behavior on opacity {
        NumberAnimation { duration: pastille.dureeAnim * 0.6 }
    }
    Behavior on scale {
        NumberAnimation {
            duration: pastille.dureeAnim
            easing.type: Easing.OutBack
        }
    }
    color: Theme.panneau
    border.width: 1
    border.color: pastille.mode === "notif" || pastille.mode === "batterie" || pastille.historique ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55) : Theme.trait
    clip: true
    Behavior on width {
        NumberAnimation {
            duration: pastille.dureeAnim
            easing.type: Easing.OutBack
            easing.overshoot: 1.1
        }
    }
    Behavior on height {
        NumberAnimation {
            duration: pastille.dureeAnim
            easing.type: Easing.OutBack
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        // Souris sur une notification : son temps s'arrête
        onContainsMouseChanged: pastille.survolNotif = containsMouse && pastille.mode === "notif"
        onClicked: {
            if (pastille.mode === "projection")
                return;
            if (pastille.mode === "notif" && pastille.notifCourante)
                pastille.clicNotif();
            else
                pastille.basculerHistorique();
        }
    }

    // Repos : le logo (éteint, ou allumé s'il y a des notifications non lues),
    // et les témoins vie privée s'ils sont actifs.
    Row {
        anchors.centerIn: parent
        spacing: 8
        opacity: pastille.mode === "" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: 160 }
        }
        Logo {
            anchors.verticalCenter: parent.verticalCenter
            allume: pastille.nonLues > 0
            taille: 18
        }
        Text {
            visible: pastille.nonLues > 0
            anchors.verticalCenter: parent.verticalCenter
            text: pastille.nonLues
            color: Theme.accentTexte
            font.family: Theme.police
            font.pixelSize: 13
            font.weight: Font.Bold
        }
        Rectangle {
            visible: pastille.temoins
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 18
            color: Theme.trait
        }
        Row {
            id: rangTemoins
            visible: pastille.temoins
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Temoin {
                visible: pastille.micros.length > 0
                libelle: Langue.t("Micro")
                couleur: Theme.accent
                applis: pastille.nomsApplis(pastille.micros)
            }
            Temoin {
                visible: pastille.videos.length > 0 && !pastille.enregistre
                libelle: Langue.t("Caméra / écran")
                couleur: Theme.accentTexte
                applis: pastille.nomsApplis(pastille.videos)
            }
            Temoin {
                visible: pastille.enregistre
                cliquable: true
                libelle: Langue.t("Enregistrement ") + pastille.duree(pastille.secondesEnregistrement) + "  ■"
                couleur: Theme.alerte
                onClic: pastille.enregistrer(false)
            }
            // Projecteur en noir ou figé : bien visible sur ton écran, clic pour reprendre
            Temoin {
                visible: pastille.etatProjecteur !== ""
                cliquable: true
                libelle: (pastille.etatProjecteur === "noir" ? Langue.t("Projecteur noir") : Langue.t("Projecteur figé")) + "  ▶"
                couleur: Theme.accent
                onClic: pastille.projecteur.reprendre()
            }
            // Présentation : clic pour les outils (noir, figer, loupe, fin)
            Temoin {
                visible: pastille.presentation
                cliquable: true
                libelle: Langue.t("Présentation  ▾")
                couleur: Theme.bouton
                sombre: false
                onClic: pastille.ouvrirOutils()
            }
            Repeater {
                model: pastille.disques
                delegate: Temoin {
                    required property var modelData
                    disquette: true
                    cliquable: true
                    libelle: pastille.ejection === modelData.chemin ? Langue.t("Éjection…") : (modelData.nom.length > 14 ? modelData.nom.slice(0, 13) + "…" : modelData.nom) + "  ⏏"
                    couleur: Theme.bouton
                    sombre: false
                    teinteDisquette: modelData.genre === "cle" ? Theme.accent : Theme.texte
                    onClic: pastille.ejecter(modelData)
                }
            }
            Temoin {
                visible: pastille.eveille && !pastille.presentation
                cliquable: true
                libelle: Langue.t("Éveillé")
                couleur: Theme.bouton
                sombre: false
                onClic: pastille.eveille = false
            }
        }
    }

    // Notification
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 20
        spacing: 12
        opacity: pastille.mode === "notif" && !pastille.deplie ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: 200 }
        }
        Rectangle {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            radius: 20
            color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
            Logo {
                anchors.centerIn: parent
                taille: 22
                SequentialAnimation on scale {
                    running: pastille.mode === "notif" && !Theme.eco
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.08; duration: 500; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0.96; duration: 500; easing.type: Easing.InOutSine }
                }
            }
        }
        Image {
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            source: pastille.icone(pastille.notifCourante)
            sourceSize.width: 28
            sourceSize.height: 28
            // Icône introuvable : pas de damier magenta, pas de place perdue
            visible: source != "" && status !== Image.Error
        }
        ColumnLayout {
            spacing: 0
            Layout.fillWidth: true
            Text {
                text: pastille.notifCourante ? (pastille.notifCourante.appName || pastille.notifCourante.summary) : ""
                color: Theme.texte
                font.family: Theme.police
                font.pixelSize: 14
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                text: pastille.notifCourante ? [pastille.notifCourante.appName ? pastille.notifCourante.summary : "", pastille.notifCourante.body].filter(s => s).join(" — ") : ""
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 13
                elide: Text.ElideRight
                maximumLineCount: 1
                Layout.fillWidth: true
            }
        }
        Text {
            visible: pastille.codeDe(pastille.notifCourante) === ""
            text: (pastille.repetitions[pastille.notifCourante ? pastille.notifCourante.id : -1] || 1) > 1 ? "×" + pastille.repetitions[pastille.notifCourante.id] : "maintenant"
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 12
        }
        Pilule {
            visible: pastille.codeDe(pastille.notifCourante) !== ""
            libelle: Langue.t("Copier ") + pastille.codeDe(pastille.notifCourante)
            actif: true
            onClic: {
                pastille.copier(pastille.codeDe(pastille.notifCourante));
                pastille.notifSuivante();
            }
        }
    }

    // Notification dépliée (premier clic) : texte entier, boutons d'action,
    // réponse directe. Deuxième clic (hors boutons) : ouvre l'appli.
    ColumnLayout {
        id: colonneDepliee
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        spacing: 8
        opacity: pastille.mode === "notif" && pastille.deplie ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: 200 }
        }
        readonly property var n: pastille.notifCourante
        readonly property string code: pastille.codeDe(n)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Image {
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                source: pastille.icone(colonneDepliee.n)
                sourceSize.width: 24
                sourceSize.height: 24
                visible: source != "" && status === Image.Ready
            }
            Text {
                Layout.fillWidth: true
                text: colonneDepliee.n ? (colonneDepliee.n.appName || "") : ""
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
        Text {
            Layout.fillWidth: true
            text: colonneDepliee.n ? (colonneDepliee.n.summary || "") : ""
            color: Theme.texte
            font.family: Theme.police
            font.pixelSize: 14
            font.weight: Font.DemiBold
            wrapMode: Text.Wrap
        }
        Text {
            Layout.fillWidth: true
            visible: text !== ""
            text: colonneDepliee.n ? (colonneDepliee.n.body || "") : ""
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 13
            wrapMode: Text.Wrap
            maximumLineCount: 8
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }
        Flow {
            Layout.fillWidth: true
            visible: colonneDepliee.code !== "" || pastille.actionsDe(colonneDepliee.n).length > 0
            spacing: 6
            Pilule {
                visible: colonneDepliee.code !== ""
                libelle: Langue.t("Copier ") + colonneDepliee.code
                actif: true
                onClic: {
                    pastille.copier(colonneDepliee.code);
                    pastille.notifSuivante();
                }
            }
            Repeater {
                model: pastille.actionsDe(colonneDepliee.n)
                delegate: Pilule {
                    required property var modelData
                    libelle: modelData.text
                    onClic: {
                        modelData.invoke();
                        pastille.notifSuivante();
                    }
                }
            }
        }
        ChampReponse {
            visible: !!(colonneDepliee.n && colonneDepliee.n.hasInlineReply)
            notification: colonneDepliee.n
            onEnvoye: pastille.notifSuivante()
        }
    }

    // Volume (PC ou enceintes réseau) et luminosité
    RowLayout {
        id: rangVolume
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        spacing: 14
        readonly property bool externe: pastille.mode === "volumeExterne"
        readonly property bool muetAffiche: externe ? pastille.muetExterne : pastille.muet
        opacity: pastille.mode === "volume" || pastille.mode === "luminosite" || externe ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: 200 }
        }
        Icone {
            nom: pastille.mode === "luminosite" ? "luminosite" : (rangVolume.muetAffiche ? "muet" : "volume")
            taille: 20
        }
        // Enceintes réglées : leur nom (« Salon »), pour savoir que ce n'est pas le PC
        Text {
            visible: rangVolume.externe
            Layout.maximumWidth: 120
            text: pastille.nomExterne
            elide: Text.ElideRight
            color: Theme.texte
            font.family: Theme.police
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 6
            radius: 3
            color: Theme.voile(0.14)
            Rectangle {
                readonly property real niveau: pastille.mode === "luminosite" ? pastille.niveauLum / 100
                    : rangVolume.externe ? (pastille.muetExterne ? 0 : pastille.volumeExterne / 100)
                    : (pastille.muet ? 0 : Math.min(1, pastille.volume))
                width: parent.width * niveau
                height: parent.height
                radius: 3
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Theme.accentFonce }
                    GradientStop { position: 0.6; color: Theme.accent }
                    GradientStop { position: 1; color: Theme.accentClair }
                }
                Behavior on width {
                    NumberAnimation { duration: 120 }
                }
            }
        }
        Text {
            Layout.preferredWidth: 32
            horizontalAlignment: Text.AlignRight
            text: pastille.mode === "luminosite" ? pastille.niveauLum
                : rangVolume.externe ? (pastille.muetExterne ? "—" : pastille.volumeExterne)
                : (pastille.muet ? "—" : Math.round(pastille.volume * 100))
            color: Theme.texte
            font.family: Theme.police
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
    }

    // Choix d'affichage (Super+P)
    Item {
        anchors.fill: parent
        opacity: pastille.mode === "projection" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: 200 }
        }
        Text {
            visible: pastille.messageProjection !== ""
            anchors.centerIn: parent
            width: parent.width - 36
            horizontalAlignment: Text.AlignHCenter
            text: pastille.messageProjection
            color: Theme.texte
            font.family: Theme.police
            font.pixelSize: 13
            elide: Text.ElideRight
        }
        Row {
            visible: pastille.messageProjection === ""
            anchors.centerIn: parent
            spacing: 6
            Repeater {
                model: pastille.modesProjection
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool choisi: pastille.choixProjection === index
                    width: 112
                    height: 40
                    radius: 20
                    color: choisi ? Theme.accent : Theme.bouton
                    border.width: pastille.modeProjection === modelData.id && !choisi ? 1 : 0
                    border.color: Theme.accent
                    Behavior on color {
                        ColorAnimation { duration: 120 }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: parent.modelData.nom
                        color: parent.choisi ? Theme.surAccent : Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pastille.appliquerProjection(parent.index)
                    }
                }
            }
        }
    }

    // Outils de présentation
    Row {
        anchors.centerIn: parent
        spacing: 6
        opacity: pastille.mode === "outils" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: 200 }
        }
        Repeater {
            model: [
                { id: "noir", nom: Langue.t("Écran noir"), touche: "Super+Alt+B" },
                { id: "fige", nom: Langue.t("Figer"), touche: "Super+Alt+F" },
                { id: "loupe", nom: Langue.t("Loupe"), touche: "Super+Alt+Z" },
                { id: "fin", nom: Langue.t("Fin"), touche: "" }
            ]
            delegate: Rectangle {
                required property var modelData
                readonly property bool actif: (modelData.id === "noir" && pastille.etatProjecteur === "noir")
                    || (modelData.id === "fige" && pastille.etatProjecteur === "fige")
                    || (modelData.id === "loupe" && pastille.projecteur && pastille.projecteur.loupe > 1)
                width: 136
                height: 44
                radius: 22
                color: actif ? Theme.accent : (zoneOutil.containsMouse ? Theme.carteChoisie : Theme.bouton)
                Column {
                    anchors.centerIn: parent
                    spacing: 0
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.parent.modelData.nom
                        color: parent.parent.actif ? Theme.surAccent : Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    Text {
                        visible: parent.parent.modelData.touche !== ""
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.parent.modelData.touche
                        color: parent.parent.actif ? Theme.surAccent : Theme.discret
                        font.family: Theme.policeMono
                        font.pixelSize: 9
                    }
                }
                MouseArea {
                    id: zoneOutil
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pastille.outil(parent.modelData.id)
                }
            }
        }
    }

    // Batterie faible
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 8
        spacing: 14
        opacity: pastille.mode === "batterie" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: 200 }
        }
        Icone {
            nom: "batterie"
            couleur: Theme.accent
            taille: 22
        }
        ColumnLayout {
            spacing: 0
            Layout.fillWidth: true
            Text {
                text: Langue.t("Batterie faible — ") + Math.round(pastille.pctBatt * 100) + " %"
                color: Theme.texte
                font.family: Theme.police
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
            Text {
                text: Langue.t("Branche le chargeur")
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 12
            }
        }
        Rectangle {
            Layout.preferredHeight: 44
            Layout.preferredWidth: texteEco.implicitWidth + 32
            radius: 22
            color: Theme.accent
            Text {
                id: texteEco
                anchors.centerIn: parent
                text: Langue.t("Économie d'énergie")
                color: Theme.surAccent
                font.family: Theme.police
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    Quickshell.execDetached(["powerprofilesctl", "set", "power-saver"]);
                    pastille.mode = "";
                }
            }
        }
    }
}
