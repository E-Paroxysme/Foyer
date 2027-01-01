// Géré par Foyer. Réglages › Wi-Fi. Les données et les actions sont dans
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
    spacing: 8
    Carte {
        Layout.fillWidth: true
        LigneInter {
            titre: Langue.t("Mode avion")
            aide: Langue.t("Coupe le Wi-Fi et le Bluetooth d'un coup")
            actif: reglages.r("avion", false)
            onBascule: v => reglages.basculerAvion(v)
        }
    }
    Etiquette { texte: reglages.wifi.actif ? Langue.t("Réseaux disponibles") : Langue.t("Wi-Fi désactivé"); Layout.topMargin: 4 }
    Text {
        visible: reglages.wifi.actif && (reglages.wifi.reseaux || []).length === 0
        text: Langue.t("Recherche des réseaux…")
        color: Theme.discret
        font.family: Theme.police
        font.pixelSize: 14
    }
    Repeater {
        model: reglages.wifi.actif ? reglages.wifi.reseaux : []
        delegate: Rectangle {
            id: reseau
            required property var modelData
            readonly property bool deplie: reglages.saisieWifi === modelData.nom
            Layout.fillWidth: true
            implicitHeight: 48 + (deplie ? 46 : 0)
            radius: 16
            color: Theme.plaque(modelData.connecte || deplie ? 0.07 : 0.035)
            border.width: 1
            border.color: modelData.connecte ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45) : (Theme.retro ? Theme.moduleBord : Theme.voile(0.06))
            RowLayout {
                x: 14
                width: parent.width - 28
                height: 48
                spacing: 12
                Row {
                    spacing: 2
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredHeight: 13
                    Repeater {
                        model: 4
                        delegate: Rectangle {
                            required property int index
                            y: 13 - height
                            width: 3
                            height: 4 + index * 3
                            radius: 1
                            color: reseau.modelData.force >= (index + 1) * 22 ? Theme.texte : Qt.rgba(Theme.texte.r, Theme.texte.g, Theme.texte.b, 0.2)
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: reseau.modelData.nom
                    color: Theme.texte
                    font.family: Theme.police
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
                Text {
                    text: reseau.modelData.connecte ? Langue.t("Connecté") : (reseau.modelData.connu ? Langue.t("Enregistré") : "")
                    color: reseau.modelData.connecte ? Theme.accentTexte : Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 12
                }
                Icone {
                    visible: reseau.modelData.protege
                    nom: "cadenas"
                    taille: 14
                    couleur: Theme.discret
                }
                Bouton {
                    visible: reseau.modelData.connu
                    texte: Langue.t("Oublier")
                    onClic: reglages.agir(["wifi-oublier", reseau.modelData.nom], () => reglages.lireWifi())
                }
            }
            MouseArea {
                width: parent.width - 100
                height: 48
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const w = reseau.modelData;
                    if (w.connecte) return;
                    if (w.protege && !w.connu) {
                        reglages.saisieWifi = reseau.deplie ? "" : w.nom;
                        return;
                    }
                    reglages.message = "";
                    reglages.agir(["wifi-connecter", w.nom], () => reglages.lireWifi(), Langue.t("Connexion à « ") + w.nom + Langue.t(" » impossible."), "");
                }
            }
            RowLayout {
                visible: reseau.deplie
                x: 33
                y: 48
                width: parent.width - 47
                spacing: 8
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: 10
                    color: Qt.rgba(0, 0, 0, 0.2)
                    border.width: 1
                    border.color: Theme.trait
                    TextField {
                        id: mdp
                        anchors.fill: parent
                        background: null
                        echoMode: TextInput.Password
                        placeholderText: Langue.t("Mot de passe")
                        placeholderTextColor: Theme.discret
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 13
                        onVisibleChanged: if (visible) forceActiveFocus()
                        Keys.onReturnPressed: connecter.clic()
                        Keys.onEscapePressed: reglages.saisieWifi = ""
                    }
                }
                Bouton {
                    id: connecter
                    texte: Langue.t("Se connecter")
                    plein: true
                    onClic: {
                        const nom = reseau.modelData.nom;
                        reglages.saisieWifi = "";
                        reglages.message = "";
                        reglages.agir(["wifi-connecter", nom], () => reglages.lireWifi(), Langue.t("Connexion à « ") + nom + Langue.t(" » impossible : mot de passe ?"), mdp.text);
                    }
                }
            }
        }
    }
    Lien {
        texte: Langue.t("Réglages avancés… (réseau caché, Wi-Fi d'entreprise, IP fixe)")
        onClic: reglages.terminal(Langue.t("Réseau"), ["nmtui"])
    }
    // Réseau de confiance : les appareils du réseau local peuvent joindre ce PC
    Carte {
        id: carteConfiance
        Layout.fillWidth: true
        readonly property var conf: reglages.etat.confidentialite ? (reglages.etat.confidentialite.confiance || {}) : ({})
        visible: conf.disponible === true
        LigneInter {
            titre: carteConfiance.conf.reseau ? Langue.t("Réseau de confiance : %1").arg(carteConfiance.conf.reseau) : Langue.t("Réseau de confiance")
            aide: Langue.t("Les appareils de ce réseau peuvent joindre ce PC : enceintes Sonos, Chromecast, télés DLNA. À activer chez toi seulement, pas sur un réseau public ou d'établissement.")
            enabled: !!carteConfiance.conf.reseau
            actif: carteConfiance.conf.actif === true
            onBascule: v => reglages.agir(["confidentialite", "confiance=" + (v ? 1 : 0)], () => reglages.lireEtat(), Langue.t("Changement refusé."))
        }
    }
    // DNS : qui voit les sites que tu visites
    Carte {
        Layout.fillWidth: true
        Etiquette { texte: Langue.t("Noms des sites (DNS)") }
        Text {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 12
            text: Langue.t("Souple : chiffré vers Quad9 quand le réseau le permet, sinon en clair, Internet ne coupe jamais. Strict : toujours chiffré, mais plus rien ne marche si le réseau le bloque. Réseau : celui de la box ou du Wi-Fi, utile pour les Wi-Fi d'hôtel ou de gare à page de connexion.")
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            readonly property string mode: reglages.etat.confidentialite ? (reglages.etat.confidentialite.dns || "souple") : "souple"
            Repeater {
                model: [["souple", Langue.t("Souple")], ["strict", Langue.t("Strict")], ["reseau", Langue.t("Réseau")]]
                delegate: Bouton {
                    required property var modelData
                    Layout.fillWidth: true
                    texte: modelData[1]
                    plein: parent.mode === modelData[0]
                    onClic: reglages.agir(["confidentialite", "dns=" + modelData[0]], () => reglages.lireEtat(), Langue.t("Changement refusé."))
                }
            }
        }
    }
}
