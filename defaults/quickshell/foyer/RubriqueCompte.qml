// Géré par Foyer. Réglages › Compte. Les données et les actions sont dans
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

RowLayout {
    required property var reglages
    spacing: 22
    ColumnLayout {
        Layout.alignment: Qt.AlignTop
        Layout.preferredWidth: 160
        spacing: 10
        Avatar { taille: 112; Layout.alignment: Qt.AlignHCenter; nom: reglages.etat.compte ? reglages.etat.compte.nom : ""; photo: reglages.etat.compte && reglages.etat.compte.photo ? reglages.etat.compte.photoChemin : "" }
        Bouton {
            Layout.alignment: Qt.AlignHCenter
            texte: Langue.t("Changer la photo")
            onClic: { reglages.choixImage = "photo"; reglages.lireImages(); }
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Langue.t("Aussi sur l'écran de verrouillage")
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 11
            wrapMode: Text.Wrap
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignTop
        spacing: 10
        Etiquette { texte: Langue.t("Nom affiché") }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 42
            radius: 12
            color: Qt.rgba(0, 0, 0, 0.2)
            border.width: 1
            border.color: champNom.activeFocus ? Theme.accent : Theme.trait
            TextField {
                id: champNom
                anchors.fill: parent
                anchors.leftMargin: 6
                background: null
                color: Theme.texte
                font.family: Theme.police
                font.pixelSize: 15
                text: reglages.etat.compte ? reglages.etat.compte.nom : ""
                onEditingFinished: {
                    if (reglages.etat.compte && text.trim() && text.trim() !== reglages.etat.compte.nom)
                        reglages.agir(["nom", text.trim()], () => reglages.lireEtat());
                }
                Keys.onEscapePressed: reglages.retour()
            }
        }
        Ligne { titre: Langue.t("Nom d'utilisateur"); valeur: reglages.etat.compte ? reglages.etat.compte.utilisateur : "" }
        Ligne {
            titre: Langue.t("Mot de passe")
            bouton: Langue.t("Changer…")
            onAction: reglages.terminal(Langue.t("Mot de passe"), ["passwd"])
        }
    }
    // Ouverture de session : écran de connexion, directe, console
    Etiquette { texte: Langue.t("Ouverture de session"); Layout.topMargin: 6 }
    Carte {
        Layout.fillWidth: true
        Component.onCompleted: reglages.lireSession()
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: [["graphique", Langue.t("Écran de connexion")], ["directe", Langue.t("Directe")], ["console", Langue.t("Console")]]
                delegate: Bouton {
                    required property var modelData
                    texte: modelData[1]
                    plein: (reglages.session.connexion || "graphique") === modelData[0]
                    actif: modelData[0] !== "directe" || reglages.session.chiffre === true
                    onClic: if ((reglages.session.connexion || "graphique") !== modelData[0])
                        reglages.terminalGarde(Langue.t("Ouverture de session"), ["foyer", "connexion", modelData[0]])
                }
            }
            Item { Layout.fillWidth: true }
        }
        Text {
            Layout.fillWidth: true
            text: ({
                graphique: Langue.t("Écran de connexion : nom et mot de passe à chaque démarrage."),
                directe: Langue.t("Directe : la session s'ouvre après la phrase de passe du disque, sans second mot de passe. L'écran de verrouillage protège ensuite la session."),
                console: Langue.t("Console : connexion en mode texte, pour dépanner. La session graphique se lance à la main.")
            })[reglages.session.connexion || "graphique"] + (reglages.session.chiffre === false ? Langue.t(" « Directe » n'est possible qu'avec un disque chiffré.") : "")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
            wrapMode: Text.Wrap
        }
        Text {
            Layout.fillWidth: true
            text: Langue.t("Le changement demande ton mot de passe et prend effet au prochain démarrage.")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
            wrapMode: Text.Wrap
        }
    }
}
