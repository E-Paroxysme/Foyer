// Géré par Foyer. Nouveaux chapitres posés sur le bureau : sous les fenêtres,
// au-dessus du fond d'écran (on la voit quand le bureau est dégagé).
//   clic sur un chapitre : il s'ouvre et passe en lu (historique)
//   molette au-dessus : la liste défile (façon ticket de caisse en Atelier)
//   clic droit : réglages (coin, séries suivies, notifications, historique)
// Habillage selon le thème : carte translucide, ou appareil Atelier (afficheur
// jaune pour le dernier chapitre, ticket imprimé pour les autres).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: carte
    required property var donnees
    property bool reglagesOuverts: false
    readonly property string coin: donnees.reglages.position || "bas-droite"
    readonly property bool enHaut: coin.indexOf("haut") === 0
    readonly property bool aGauche: coin.indexOf("gauche") > 0
    readonly property var liste: donnees.triees
    readonly property int largeur: 330

    anchors {
        top: carte.enHaut
        bottom: !carte.enHaut
        left: carte.aGauche
        right: !carte.aGauche
    }
    margins {
        top: 28
        bottom: 28
        left: 28
        right: 28
    }
    implicitWidth: largeur
    implicitHeight: Math.min(560, (reglagesOuverts ? panneauReglages.implicitHeight : (Theme.retro ? appareil.implicitHeight : cartePlate.implicitHeight)) + 2)
    color: "transparent"
    // Respecte les places réservées (barre du haut…) sans en réserver
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    aboveWindows: false
    WlrLayershell.namespace: "foyer-chapitres"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: reglagesOuverts ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    function quand(s) {
        return s.chapitre;
    }

    // --- Clic droit n'importe où : réglages -----------------------------------------
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: carte.reglagesOuverts = !carte.reglagesOuverts
        z: -1
    }

    // ======================= Carte translucide (thèmes sombres) =======================
    Rectangle {
        id: cartePlate
        visible: !Theme.retro && !carte.reglagesOuverts
        width: carte.largeur
        implicitHeight: colPlate.implicitHeight + 32
        height: parent.height
        radius: Theme.arrondiCarte
        color: Theme.panneau
        border.width: 1
        border.color: Theme.trait
        ColumnLayout {
            id: colPlate
            x: 16
            y: 16
            width: parent.width - 32
            spacing: 8
            RowLayout {
                spacing: 8
                Text {
                    text: Langue.t("NOUVEAUX CHAPITRES")
                    color: Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.6
                }
                Rectangle {
                    visible: carte.donnees.nouveaux > 0
                    implicitWidth: Math.max(18, nbPlate.implicitWidth + 10)
                    implicitHeight: 18
                    radius: 9
                    color: Theme.accent
                    Text { id: nbPlate; anchors.centerIn: parent; text: carte.donnees.nouveaux; color: Theme.surAccent; font.family: Theme.police; font.pixelSize: 11; font.weight: Font.Bold }
                }
            }
            Text {
                visible: carte.liste.length === 0
                Layout.fillWidth: true
                text: carte.donnees.reglages.series.length === 0 ? Langue.t("Clic droit pour choisir tes séries.") : Langue.t("Rien de neuf pour l'instant.")
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
            ListView {
                id: listePlate
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(count, 5) * 50
                visible: count > 0
                model: carte.liste
                spacing: 4
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                delegate: Rectangle {
                    id: ligne
                    required property var modelData
                    width: listePlate.width
                    height: 46
                    radius: Theme.arrondiLigne
                    readonly property bool neuf: !modelData.lu && !modelData.ancien
                    color: zoneLigne.containsMouse ? Theme.voile(0.10) : (neuf ? Theme.voile(0.06) : "transparent")
                    Rectangle {
                        id: lettre
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30
                        height: 30
                        radius: 9
                        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, ligne.modelData.lu ? 0.12 : 0.28)
                        Text { anchors.centerIn: parent; text: String(ligne.modelData.serie).charAt(0).toUpperCase(); color: Theme.accent; font.family: Theme.police; font.pixelSize: 14; font.weight: Font.Bold }
                    }
                    Column {
                        anchors { left: lettre.right; leftMargin: 10; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                        spacing: 1
                        Text { width: parent.width; elide: Text.ElideRight; text: ligne.modelData.serie; color: Theme.texte; opacity: ligne.modelData.lu ? 0.6 : 1; font.family: Theme.police; font.pixelSize: 13; font.weight: ligne.neuf ? Font.DemiBold : Font.Normal }
                        Text { width: parent.width; elide: Text.ElideRight; text: ligne.modelData.chapitre; color: Theme.discret; font.family: Theme.police; font.pixelSize: 11 }
                    }
                    Rectangle {
                        visible: ligne.neuf
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        width: 7; height: 7; radius: 4
                        color: Theme.accent
                    }
                    MouseArea {
                        id: zoneLigne
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: e => {
                            if (e.button === Qt.RightButton) carte.reglagesOuverts = true;
                            else carte.donnees.lire(ligne.modelData.id);
                        }
                    }
                }
            }
            // État du dernier passage : « Rien de neuf · vérifié à 10:50 »
            Text {
                Layout.fillWidth: true
                text: carte.donnees.etat
                color: Theme.discret
                font.family: Theme.police
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }
    }

    // ======================= Appareil Atelier (thème rétro) =======================
    Item {
        id: appareil
        visible: Theme.retro && !carte.reglagesOuverts
        width: carte.largeur
        height: parent.height
        readonly property var premier: carte.liste.length ? carte.liste[0] : null
        readonly property var reste: carte.liste.slice(1)
        implicitHeight: 112 + (reste.length ? Math.min(reste.length, 4) * 46 + 34 : 0) + 16
        Rectangle { x: 3; y: 6; width: parent.width; height: parent.height - 6; radius: 18; color: Qt.rgba(0, 0, 0, 0.12) }
        Rectangle {
            id: coque
            width: parent.width
            height: parent.height - 6
            radius: 18
            color: Theme.coque
            border.width: 1
            border.color: Theme.toucheBord
            Row {
                x: 18; y: 14; spacing: 8
                Rectangle {
                    width: 9; height: 9; radius: 5
                    anchors.verticalCenter: parent.verticalCenter
                    color: carte.donnees.nouveaux > 0 ? Theme.ledVerte : Theme.ledEteinte
                }
                Text { text: Langue.t("CHAPITRES") + "  ·  " + String(carte.donnees.etat).toUpperCase(); color: Theme.etiquette; font.family: Theme.police; font.pixelSize: 10; font.weight: Font.DemiBold; font.letterSpacing: 1.4 }
            }
            // Afficheur jaune : le chapitre le plus récent non lu (sinon le dernier)
            Rectangle {
                id: afficheur
                x: 16; y: 38
                width: parent.width - 32
                height: 58
                radius: 8
                color: Theme.afficheur
                border.width: 2
                border.color: Theme.moduleBord
                Column {
                    x: 12
                    width: parent.width - 24
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: -2
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: appareil.premier ? (appareil.premier.lu || appareil.premier.ancien ? "" : Langue.t("NOUVEAU ▸ ")) + String(appareil.premier.serie).toUpperCase()
                                               : (carte.donnees.reglages.series.length ? Langue.t("RIEN DE NEUF") : Langue.t("CLIC DROIT : SÉRIES"))
                        color: Theme.encreAfficheur
                        font.family: Theme.policeAfficheur
                        font.pixelSize: 25
                    }
                    Text {
                        visible: appareil.premier !== null
                        text: appareil.premier ? String(appareil.premier.chapitre).toUpperCase().replace("CHAPITRE ", "CH.") : ""
                        color: Theme.encreAfficheur
                        opacity: 0.75
                        font.family: Theme.policeAfficheur
                        font.pixelSize: 18
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: appareil.premier !== null
                    cursorShape: Qt.PointingHandCursor
                    onClicked: carte.donnees.lire(appareil.premier.id)
                }
            }
            // Fente + ticket imprimé qui défile à la molette
            Rectangle { visible: appareil.reste.length > 0; x: 26; y: 108; width: parent.width - 52; height: 6; radius: 3; color: Theme.toucheSombre }
            Rectangle {
                id: ticket
                visible: appareil.reste.length > 0
                x: 34; y: 111
                width: parent.width - 68
                height: Math.min(appareil.reste.length, 4) * 46 + 24
                color: Theme.toucheHaut
                border.width: 1
                border.color: Theme.creux
                clip: true
                ListView {
                    id: rouleau
                    anchors.fill: parent
                    anchors.margins: 12
                    model: appareil.reste
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Item {
                        id: billet
                        required property var modelData
                        required property int index
                        width: rouleau.width
                        height: 46
                        Column {
                            width: parent.width
                            Row {
                                width: parent.width
                                spacing: 6
                                Text { text: billet.modelData.lu || billet.modelData.ancien ? "○" : "●"; color: billet.modelData.lu || billet.modelData.ancien ? Theme.ledEteinte : Theme.accent; font.family: Theme.policeMono; font.pixelSize: 11 }
                                Text { width: parent.width - 18; elide: Text.ElideRight; text: String(billet.modelData.serie).toUpperCase(); color: Theme.encre; opacity: billet.modelData.lu ? 0.6 : 1; font.family: Theme.policeMono; font.pixelSize: 11; font.weight: Font.Medium }
                            }
                            Text { leftPadding: 17; text: String(billet.modelData.chapitre).replace("Chapitre", "ch."); color: Theme.etiquette; font.family: Theme.policeMono; font.pixelSize: 10 }
                        }
                        // Pointillés entre deux lignes du ticket
                        Row {
                            visible: billet.index < appareil.reste.length - 1
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 6
                            spacing: 4
                            Repeater { model: Math.floor(rouleau.width / 8); delegate: Rectangle { width: 4; height: 1; color: Theme.moduleBord } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: e => {
                                if (e.button === Qt.RightButton) carte.reglagesOuverts = true;
                                else carte.donnees.lire(billet.modelData.id);
                            }
                        }
                    }
                }
            }
            // Bord déchiré du ticket
            Row {
                visible: ticket.visible
                x: ticket.x
                y: ticket.y + ticket.height - 3
                Repeater { model: Math.ceil(ticket.width / 12); delegate: Rectangle { width: 12; height: 6; rotation: 45; color: Theme.toucheHaut } }
            }
        }
    }

    // ======================= Réglages (clic droit) =======================
    Rectangle {
        id: panneauReglages
        visible: carte.reglagesOuverts
        width: carte.largeur
        height: parent.height
        implicitHeight: colReglages.implicitHeight + 32
        radius: Theme.retro ? 18 : Theme.arrondiCarte
        color: Theme.retro ? Theme.coque : Theme.panneau
        border.width: 1
        border.color: Theme.retro ? Theme.toucheBord : Theme.trait
        Flickable {
            anchors.fill: parent
            anchors.margins: 16
            contentHeight: colReglages.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
                id: colReglages
                width: parent.width
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; text: Langue.t("Nouveaux chapitres"); color: Theme.encreModule; font.family: Theme.police; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Text {
                        text: "✕"
                        color: Theme.paleModule
                        font.pixelSize: 14
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: carte.reglagesOuverts = false }
                    }
                }
                // Coin de l'écran
                Text { text: Langue.t("Position"); color: Theme.paleModule; font.family: Theme.police; font.pixelSize: 11 }
                Row {
                    spacing: 6
                    Repeater {
                        model: [["haut-gauche", "↖"], ["haut-droite", "↗"], ["bas-gauche", "↙"], ["bas-droite", "↘"]]
                        delegate: Pilule {
                            required property var modelData
                            libelle: modelData[1]
                            actif: carte.coin === modelData[0]
                            onClic: carte.donnees.action(["position", modelData[0]])
                        }
                    }
                }
                // Séries suivies
                Text {
                    Layout.fillWidth: true
                    text: Langue.t("Séries suivies : un morceau du titre suffit si la série passe sur la page d'accueil ; sinon colle le lien de sa page (scan-manga.com/1234/Titre.html).")
                    wrapMode: Text.WordWrap
                    color: Theme.paleModule
                    font.family: Theme.police
                    font.pixelSize: 11
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: carte.donnees.reglages.series
                        delegate: Pilule {
                            required property string modelData
                            // ⚠ : ni lien de sa page, ni passage sur l'accueil → rien ne la trouve
                            libelle: (carte.donnees.introuvable(modelData) ? "⚠ " : "") + carte.donnees.titreSerie(modelData) + "  ✕"
                            onClic: carte.donnees.action(["retirer", modelData])
                        }
                    }
                }
                Text {
                    visible: carte.donnees.introuvables.length > 0
                    Layout.fillWidth: true
                    text: Langue.t("⚠ Introuvable : la série n'est pas passée sur la page d'accueil. Retire-la et colle le lien de sa page.")
                    wrapMode: Text.WordWrap
                    color: Theme.accent
                    font.family: Theme.police
                    font.pixelSize: 11
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    ChampWeb {
                        id: nouvelleSerie
                        Layout.fillWidth: true
                        indication: Langue.t("Titre, ou lien de la page de la série")
                        onAccepted: ajouter.clic()
                    }
                    Pilule {
                        id: ajouter
                        libelle: Langue.t("Ajouter")
                        onClic: {
                            if (nouvelleSerie.text.trim() === "") return;
                            carte.donnees.action(["suivre", nouvelleSerie.text.trim()]);
                            nouvelleSerie.text = "";
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; text: Langue.t("Notification à chaque sortie"); color: Theme.encreModule; font.family: Theme.police; font.pixelSize: 12 }
                    Interrupteur {
                        actif: carte.donnees.reglages.notifier !== false
                        onBascule: v => carte.donnees.action(["notifier", v ? "oui" : "non"])
                    }
                }
                // Historique des chapitres lus, avec leur lien (clic : le relire)
                Text { text: Langue.t("Historique de lecture"); color: Theme.paleModule; font.family: Theme.police; font.pixelSize: 11 }
                Text {
                    visible: carte.donnees.historique.length === 0
                    Layout.fillWidth: true
                    text: Langue.t("Vide pour l'instant : un chapitre ouvert d'ici y est noté, avec son lien.")
                    wrapMode: Text.WordWrap
                    color: Theme.encreModule
                    opacity: 0.7
                    font.family: Theme.police
                    font.pixelSize: 12
                }
                ListView {
                    id: historique
                    visible: count > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(count, 6) * 28
                    model: carte.donnees.historique
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Text {
                        required property var modelData
                        width: historique.width
                        height: 28
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        text: "↗  " + modelData.serie + " — " + modelData.chapitre + "  ·  " + new Date(modelData.lu * 1000).toLocaleDateString(Qt.locale(Langue.code === "en" ? "en_GB" : "fr_FR"), "d MMM")
                        color: zoneH.containsMouse ? Theme.accentTexte : Theme.encreModule
                        font.family: Theme.police
                        font.pixelSize: 12
                        MouseArea { id: zoneH; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: carte.donnees.lire(parent.modelData.id) }
                    }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Pilule { visible: carte.donnees.nouveaux > 0; libelle: Langue.t("Tout marquer lu"); onClic: carte.donnees.action(["tout-lu"]) }
                    Pilule { libelle: carte.donnees.enCours ? Langue.t("Vérification…") : Langue.t("Vérifier maintenant"); onClic: if (!carte.donnees.enCours) carte.donnees.verifier() }
                    Pilule { libelle: Langue.t("Masquer la carte"); onClic: { carte.reglagesOuverts = false; carte.donnees.action(["carte", "non"]); } }
                }
                Text { text: carte.donnees.etat; color: Theme.paleModule; font.family: Theme.police; font.pixelSize: 11 }
                Text {
                    visible: carte.donnees.erreur !== ""
                    Layout.fillWidth: true
                    text: Langue.t("Dernière vérification ratée : ") + carte.donnees.erreur
                    color: Theme.alerte
                    font.family: Theme.police
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}
