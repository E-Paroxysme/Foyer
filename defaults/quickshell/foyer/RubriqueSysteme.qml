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
    id: apropos
    required property var reglages
    spacing: 10
    readonly property var p: reglages.etat.pc || {}
    readonly property var a: reglages.apropos || {}
    function duree(s) {
        const j = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        return (j > 0 ? j + Langue.t(" j ") : "") + (j > 0 || h > 0 ? h + Langue.t(" h ") : "") + m + Langue.t(" min");
    }
    // Lignes de la fiche : [titre, valeur] ; aussi copiées d'un bloc (pour demander de l'aide)
    readonly property var lignes: [
        [Langue.t("Ordinateur"), ((p.fabricant || "") + " " + (p.modele || "")).trim() || "—"],
        [Langue.t("Processeur"), p.processeur || "—"],
        [Langue.t("Mémoire"), reglages.octets(p.memoire)],
        [Langue.t("Graphismes"), (a.cartes || []).join(" + ") || "—"],
        [Langue.t("Stockage"), reglages.etat.disque ? reglages.octets(reglages.etat.disque.total) : "—"],
        [Langue.t("Écrans"), (a.ecrans || []).join(", ") || "—"],
        [Langue.t("Système"), (a.systeme || "Linux") + " · Foyer " + (reglages.etat.foyer ? reglages.etat.foyer.version : "")],
        [Langue.t("Noyau Linux"), p.noyau || "—"],
        [Langue.t("Hyprland · Quickshell"), (a.hyprland || "?") + " · " + (a.quickshell || "?")],
        [Langue.t("Allumé depuis"), a.allume ? duree(a.allume) : "—"]
    ]
    Timer { id: pAproposRelire; interval: 500; onTriggered: reglages.aller("systeme", false) }
    // Nom de l'ordinateur : vu sur le réseau, par le téléphone (KDE Connect)…
    Carte {
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: apropos.a.nom || "…"; color: Theme.texte; font.family: Theme.police; font.pixelSize: 18; font.weight: Font.DemiBold }
                Text { text: Langue.t("Nom de l'ordinateur, vu sur le réseau et par ton téléphone"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12 }
            }
            Bouton { texte: Langue.t("Renommer…"); onClic: champNom.visible = !champNom.visible }
        }
        RowLayout {
            id: champNom
            visible: false
            Layout.fillWidth: true
            spacing: 8
            ChampWeb {
                id: nouveauNom
                Layout.fillWidth: true
                indication: Langue.t("Lettres sans accent, chiffres, tirets")
                onAccepted: renommer.clic()
            }
            Bouton {
                id: renommer
                texte: Langue.t("Renommer")
                plein: true
                onClic: {
                    const n = nouveauNom.text.trim();
                    if (!/^[A-Za-z0-9][A-Za-z0-9-]{0,62}$/.test(n)) {
                        reglages.message = Langue.t("Nom refusé : lettres sans accent, chiffres et tirets.");
                        return;
                    }
                    champNom.visible = false;
                    nouveauNom.text = "";
                    reglages.agir(["nom-pc", n], () => pAproposRelire.restart(), Langue.t("Nom non changé."));
                }
            }
        }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        rowSpacing: 10
        columnSpacing: 10
        Repeater {
            model: apropos.lignes
            delegate: Rectangle {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 58
                radius: 14
                color: Theme.plaque(0.045)
                border.width: Theme.retro ? 1 : 0; border.color: Theme.moduleBord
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
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Lien {
            texte: Langue.t("Mises à jour et retour en arrière…")
            onClic: reglages.aller("maj", true)
        }
        Item { Layout.fillWidth: true }
        Bouton {
            texte: Langue.t("Copier les informations")
            onClic: {
                const t = [apropos.a.nom || ""].concat(apropos.lignes.map(l => l[0] + " : " + l[1])).join("\n");
                Quickshell.execDetached(["wl-copy", t]);
                reglages.message = Langue.t("Informations copiées.");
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
