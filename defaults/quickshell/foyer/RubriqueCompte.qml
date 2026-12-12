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
        LigneSegments {
            titre: Langue.t("Langue de l'interface")
            choix: [{ nom: "Français", valeur: "fr" }, { nom: "English", valeur: "en" }]
            valeur: Langue.code
            onChoisi: v => reglages.agir(["langue", v], () => {}, Langue.t("Changement refusé."))
        }
        Ligne {
            titre: Langue.t("Fond d'écran")
            bouton: Langue.t("Changer")
            onAction: { reglages.choixImage = "fond"; reglages.lireImages(); }
        }
        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            Bouton { texte: Langue.t("Fond aux couleurs du thème"); onClic: reglages.agir(["fond", "theme"]) }
        }
    }
}
