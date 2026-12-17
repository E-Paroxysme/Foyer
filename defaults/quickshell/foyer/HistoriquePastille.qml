// Géré par Foyer. Historique des notifications (au-dessus de la pilule). Logique et données : Pastille.qml (propriété « pastille »).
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
    required property Item pilule
    id: panneau
    visible: pastille.historique
    width: 420
    height: Math.min(470, entetePanneau.height + 36 + (pastille.notifications.length === 0 ? 60 : listeNotifs.contentHeight))
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: pilule.top
    anchors.bottomMargin: 12
    radius: 26
    color: Theme.panneau
    border.width: 1
    border.color: Theme.trait
    focus: visible
    Keys.onEscapePressed: pastille.historique = false

    ColumnLayout {
        id: entetePanneau
        x: 18
        y: 16
        width: parent.width - 36
        spacing: 8
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 32
        spacing: 6
        Text {
            text: Langue.t("Notifications")
            color: Theme.texte
            font.family: Theme.police
            font.pixelSize: 15
            font.weight: Font.DemiBold
            Layout.fillWidth: true
        }
        // Ne pas déranger : un réglage qui s'allume et s'éteint, donc un interrupteur
        Text {
            text: Langue.t("Ne pas déranger")
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 12
        }
        Interrupteur {
            Layout.rightMargin: 8
            actif: pastille.nePasDeranger
            onBascule: v => pastille.nePasDeranger = v
        }
        Pilule {
            libelle: Langue.t("Tout effacer")
            onClic: {
                for (const n of pastille.notifications.slice())
                    n.dismiss();
            }
        }
    }
    // Ne pas déranger allumé : pour combien de temps (comme les durées du Wi-Fi
    // dans les réglages rapides, sans quitter l'historique)
    RowLayout {
        visible: pastille.nePasDeranger
        Layout.fillWidth: true
        spacing: 6
        Text {
            Layout.fillWidth: true
            text: pastille.finSilence > 0 ? Langue.t("Silence jusqu'à ") + Qt.formatTime(new Date(pastille.finSilence), "HH:mm")
                + (new Date(pastille.finSilence).getDate() !== new Date().getDate() ? Langue.t(" demain") : "") : Langue.t("Silence sans limite")
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 12
        }
        Repeater {
            model: [{ nom: Langue.t("1 h"), duree: 60 }, { nom: Langue.t("Demain matin"), duree: -1 }, { nom: Langue.t("Sans limite"), duree: 0 }]
            delegate: Pilule {
                required property var modelData
                libelle: modelData.nom
                actif: pastille.choixSilence === modelData.duree
                onClic: pastille.silencePour(modelData.duree)
            }
        }
    }
    }

    Text {
        visible: pastille.notifications.length === 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: entetePanneau.y + entetePanneau.height + 22
        text: Langue.t("Aucune notification")
        color: Theme.discret
        font.family: Theme.police
        font.pixelSize: 13
    }

    ListView {
        id: listeNotifs
        x: 18
        y: entetePanneau.y + entetePanneau.height + 12
        width: parent.width - 36
        height: parent.height - y - 18
        clip: true
        spacing: 8
        model: pastille.groupes
        delegate: Item {
            id: elementListe
            required property var modelData
            width: listeNotifs.width
            height: modelData.entete ? 30 : carteNotif.height
            // En-tête de groupe : nom de l'appli, nombre, « effacer »
            RowLayout {
                visible: elementListe.modelData.entete
                anchors.fill: parent
                anchors.leftMargin: 4
                anchors.topMargin: 6
                Text {
                    text: elementListe.modelData.app || ""
                    color: Theme.texte
                    font.family: Theme.police
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
                Text {
                    text: (elementListe.modelData.nombre || 0) > 1 ? String(elementListe.modelData.nombre) : ""
                    color: Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 12
                }
                Item { Layout.fillWidth: true }
                Text {
                    visible: (elementListe.modelData.nombre || 0) > 1
                    text: Langue.t("Effacer")
                    color: Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 11
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            for (const n of elementListe.modelData.notifs.slice())
                                n.dismiss();
                        }
                    }
                }
            }
        Rectangle {
            id: carteNotif
            visible: !elementListe.modelData.entete
            readonly property var modelData: elementListe.modelData.entete ? null : elementListe.modelData.n
            property bool repondre: false
            readonly property string code: pastille.codeDe(modelData)
            readonly property string lien: pastille.lienDe(modelData)
            readonly property var actions: pastille.actionsDe(modelData)
            width: listeNotifs.width
            height: modelData ? contenuNotif.implicitHeight + 24 : 0
            radius: 16
            color: zoneNotif.containsMouse ? Theme.carteChoisie : Theme.carte

            RowLayout {
                id: contenuNotif
                x: 12
                y: 12
                width: parent.width - 24
                spacing: 12
                // Icône de l'appli ; introuvable (ou pas d'icône) : son initiale,
                // plutôt qu'un vide ou le damier magenta de Qt
                Item {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    Layout.alignment: Qt.AlignTop
                    Image {
                        id: imageNotif
                        anchors.fill: parent
                        source: pastille.icone(carteNotif.modelData)
                        sourceSize.width: 32
                        sourceSize.height: 32
                        visible: status === Image.Ready
                    }
                    Rectangle {
                        anchors.fill: parent
                        visible: !imageNotif.visible
                        radius: 9
                        color: Theme.carteChoisie
                        Text {
                            anchors.centerIn: parent
                            text: String((carteNotif.modelData && (carteNotif.modelData.appName || carteNotif.modelData.summary)) || "?").charAt(0).toUpperCase()
                            color: Theme.accentTexte
                            font.family: Theme.police
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                        }
                    }
                }
                ColumnLayout {
                    spacing: 2
                    Layout.fillWidth: true
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: carteNotif.modelData ? (carteNotif.modelData.summary || carteNotif.modelData.appName || "") : ""
                            color: Theme.texte
                            font.family: Theme.police
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            visible: carteNotif.modelData && (pastille.repetitions[carteNotif.modelData.id] || 1) > 1
                            text: carteNotif.modelData ? "×" + (pastille.repetitions[carteNotif.modelData.id] || 1) : ""
                            color: Theme.accentTexte
                            font.family: Theme.policeMono
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: pastille.heure(carteNotif.modelData)
                            color: Theme.discret
                            font.family: Theme.police
                            font.pixelSize: 11
                        }
                    }
                    Text {
                        visible: text !== ""
                        text: carteNotif.modelData ? (carteNotif.modelData.body || "") : ""
                        color: Theme.discret
                        font.family: Theme.police
                        font.pixelSize: 13
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        Layout.fillWidth: true
                    }
                    // Code, lien et boutons d'action, utilisables sur la carte
                    Flow {
                        visible: carteNotif.code !== "" || carteNotif.lien !== "" || carteNotif.actions.length > 0
                            || !!(carteNotif.modelData && carteNotif.modelData.hasInlineReply)
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 6
                        Pilule {
                            visible: carteNotif.code !== ""
                            libelle: Langue.t("Copier ") + carteNotif.code
                            actif: true
                            onClic: pastille.copier(carteNotif.code)
                        }
                        Pilule {
                            visible: carteNotif.lien !== ""
                            libelle: Langue.t("Ouvrir le lien")
                            onClic: {
                                Quickshell.execDetached(["xdg-open", carteNotif.lien]);
                                pastille.historique = false;
                            }
                        }
                        Repeater {
                            model: carteNotif.actions
                            delegate: Pilule {
                                required property var modelData
                                libelle: modelData.text
                                onClic: modelData.invoke()
                            }
                        }
                        // Réponse directe (messageries) : ouvre le champ sous la carte
                        Pilule {
                            visible: !!(carteNotif.modelData && carteNotif.modelData.hasInlineReply)
                            libelle: Langue.t("Répondre")
                            actif: carteNotif.repondre
                            onClic: {
                                carteNotif.repondre = !carteNotif.repondre;
                                if (carteNotif.repondre)
                                    Qt.callLater(() => champCarte.prendreFocus());
                            }
                        }
                    }
                    ChampReponse {
                        id: champCarte
                        visible: carteNotif.repondre
                        notification: carteNotif.modelData
                        onEnvoye: carteNotif.repondre = false
                    }
                }
                Bouton {
                    icone: "fermer"
                    rond: true
                    Layout.alignment: Qt.AlignTop
                    onClic: carteNotif.modelData.dismiss()
                }
            }
            MouseArea {
                id: zoneNotif
                z: -1
                anchors.fill: parent
                anchors.rightMargin: 48
                hoverEnabled: true
                onClicked: if (carteNotif.modelData) pastille.ouvrirNotif(carteNotif.modelData)
            }
        }
        }
    }
}
