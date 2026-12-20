// Géré par Foyer. Réglages › Téléphone et sauvegarde. Les données et les actions sont dans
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
    // Sauvegarde des fichiers (Déjà Dup) et téléphone (KDE Connect)
    Carte {
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: Langue.t("Sauvegarde de tes fichiers"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
                Text { Layout.fillWidth: true; text: Langue.t("Sur une clé ou un disque USB, chiffrée, automatique (Déjà Dup). Les instantanés ne protègent pas d'une panne du disque."); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12; wrapMode: Text.Wrap }
            }
            Bouton { texte: Langue.t("Ouvrir"); onClic: { Quickshell.execDetached([Foyer.lanceur, "--", "deja-dup"]); reglages.fermer(); } }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: Langue.t("Téléphone (KDE Connect)"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
                Text { Layout.fillWidth: true; text: Langue.t("Fichiers, notifications et presse-papiers avec ton Android (appli KDE Connect), sur le même Wi-Fi."); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12; wrapMode: Text.Wrap }
            }
            Bouton { texte: Langue.t("Associer"); onClic: { Quickshell.execDetached([Foyer.lanceur, "--", "kdeconnect-app"]); reglages.fermer(); } }
        }
    }
}
