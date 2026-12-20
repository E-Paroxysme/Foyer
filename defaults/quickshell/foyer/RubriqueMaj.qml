// Géré par Foyer. Réglages › Mises à jour et restauration. Les données et les actions sont dans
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
    spacing: 10
    Carte {
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: "Foyer " + (reglages.etat.foyer ? reglages.etat.foyer.version : ""); color: Theme.texte; font.family: Theme.police; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text { text: Langue.t("Mises à jour avec instantané Btrfs avant chaque changement"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12 }
            }
            Bouton { texte: Langue.t("Version précédente"); onClic: reglages.terminal("Foyer", ["foyer", "rollback"]) }
            Bouton {
                texte: reglages.pastille && reglages.pastille.majDispo > 0 ? Langue.t("Mettre à jour (") + reglages.pastille.majDispo + ")" : Langue.t("Mettre à jour")
                plein: true
                onClic: { if (reglages.pastille) reglages.pastille.mettreAJour(); reglages.fermer(); }
            }
        }
    }
    // Filet de sécurité du démarrage (modules/85-secours.sh)
    Etiquette { texte: Langue.t("Démarrage de secours"); Layout.topMargin: 6 }
    Carte {
        Layout.fillWidth: true
        Ligne {
            titre: Langue.t("Image du dernier démarrage réussi")
            valeur: reglages.session.secoursDemarre ? Langue.t("⚠ démarré dessus : l'image normale n'a pas démarré")
                  : (reglages.session.secoursGarde ? Langue.t("gardée le ") + new Date(reglages.session.secoursGarde * 1000).toLocaleDateString(Qt.locale(Langue.locale), "d MMM yyyy")
                  : (reglages.session.secoursActif ? Langue.t("pas encore gardée") : Langue.t("pas en place")))
        }
        Text {
            Layout.fillWidth: true
            text: reglages.session.secoursDemarre
                  ? Langue.t("Lance « Vérifier le système » : il indique comment réparer l'image normale.")
                  : Langue.t("Si une mise à jour empêche de démarrer, le menu de démarrage s'affiche tout seul et propose « Foyer — dernier démarrage réussi ».")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
            wrapMode: Text.Wrap
        }
    }
    Etiquette { texte: Langue.t("Instantanés Btrfs"); Layout.topMargin: 6 }
    Carte {
        Layout.fillWidth: true
        Text {
            visible: !reglages.instantanes.disponible
            Layout.fillWidth: true
            text: Langue.t("Instantanés non disponibles (système de fichiers autre que Btrfs, ou accès pas encore donné : lance foyer update).")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
            wrapMode: Text.Wrap
        }
        Text {
            visible: reglages.instantanes.disponible
            Layout.fillWidth: true
            text: Langue.t("Un état du système est gardé avant et après chaque installation. Pour revenir en arrière, redémarre et choisis l'instantané dans le menu de démarrage ; pour récupérer un fichier, parcours-le.")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
            wrapMode: Text.Wrap
        }
        Repeater {
            model: reglages.instantanes.liste.slice(0, 8)
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 10
                Text { text: Langue.t("n° ") + modelData.numero; color: Theme.discret; font.family: Theme.police; font.pixelSize: 12; Layout.preferredWidth: 44 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text { Layout.fillWidth: true; text: modelData.description || Langue.t("Instantané"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 13; elide: Text.ElideRight }
                    Text { text: modelData.date; color: Theme.discret; font.family: Theme.police; font.pixelSize: 11 }
                }
                Bouton {
                    texte: Langue.t("Parcourir")
                    onClic: { Quickshell.execDetached(["xdg-open", "/.snapshots/" + parent.modelData.numero + "/snapshot"]); reglages.fermer(); }
                }
            }
        }
        RowLayout {
            visible: reglages.instantanes.disponible
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            Bouton { texte: Langue.t("Créer un instantané maintenant"); onClic: reglages.agir(["instantanes", "creer"], () => reglages.lireInstantanes(), Langue.t("Instantané non créé.")) }
        }
    }
}
