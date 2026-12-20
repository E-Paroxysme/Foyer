// Géré par Foyer. Réglages › À propos. Les données et les actions sont dans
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
        Ligne {
            titre: "Foyer " + (reglages.etat.foyer ? reglages.etat.foyer.version : "")
            valeur: Langue.t("Mises à jour et retour en arrière")
            bouton: Langue.t("Ouvrir")
            onAction: reglages.aller("maj", true)
        }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        rowSpacing: 10
        columnSpacing: 10
        Repeater {
            model: {
                const p = reglages.etat.pc || {};
                return [[Langue.t("Ordinateur"), ((p.fabricant || "") + " " + (p.modele || "")).trim() || "—"], [Langue.t("Processeur"), p.processeur || "—"],
                        [Langue.t("Mémoire"), reglages.octets(p.memoire)], [Langue.t("Graphismes"), Theme.eco ? Langue.t("Profil économe") : Langue.t("Profil normal")], [Langue.t("Noyau Linux"), p.noyau || "—"]];
            }
            delegate: Rectangle {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 58
                radius: 14
                color: Theme.voile(0.045)
                Column {
                    x: 14; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 28
                    spacing: 2
                    Text { text: parent.parent.modelData[0]; color: Theme.discret; font.family: Theme.police; font.pixelSize: 12 }
                    Text { width: parent.width; text: parent.parent.modelData[1]; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; elide: Text.ElideRight }
                }
            }
        }
    }
    // Entretien : commandes de diagnostic, dans un terminal qui reste ouvert
    Etiquette { texte: Langue.t("Entretien"); Layout.topMargin: 6 }
    Carte {
        Layout.fillWidth: true
        Ligne {
            titre: Langue.t("Vérifier le système")
            valeur: Langue.t("Démarrage, connexion, services, réseau")
            bouton: Langue.t("Vérifier")
            onAction: reglages.terminalGarde(Langue.t("Vérifier le système"), ["foyer", "verifier"])
        }
        Ligne {
            titre: Langue.t("Mesurer la réactivité")
            valeur: Langue.t("Hub, applications, mémoire, démarrage")
            bouton: Langue.t("Mesurer")
            onAction: reglages.terminalGarde(Langue.t("Mesurer la réactivité"), ["foyer", "mesure"])
        }
        Ligne {
            titre: Langue.t("Redémarrer le hub")
            valeur: Langue.t("S'il est figé ou n'affiche plus quelque chose")
            bouton: Langue.t("Redémarrer")
            // Le service systemd relance le hub (la commande part du hub lui-même : elle
            // doit confier le redémarrage à systemd, pas tuer le hub puis le relancer).
            onAction: { reglages.fermer(); Quickshell.execDetached(["sh", "-c", "systemctl --user restart foyer-hub.service || systemd-run --user --quiet --collect foyer hub"]); }
        }
    }
}
