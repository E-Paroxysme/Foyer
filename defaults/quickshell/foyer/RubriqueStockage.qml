// Géré par Foyer. Réglages › Stockage. Les données et les actions sont dans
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
        id: carteDisque
        Layout.fillWidth: true
        readonly property var d: reglages.stockage || reglages.etat.disque || { utilise: 0, total: 1 }
        RowLayout {
            Layout.fillWidth: true
            Text { text: Langue.t("Espace disque"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
            Text { text: reglages.octets(carteDisque.d.utilise) + Langue.t(" sur ") + reglages.octets(carteDisque.d.total); color: Theme.discret; font.family: Theme.police; font.pixelSize: 13 }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 8
            radius: 4
            color: Theme.voile(0.12)
            Rectangle { width: parent.width * Math.min(1, carteDisque.d.utilise / Math.max(1, carteDisque.d.total)); height: 8; radius: 4; color: Theme.accent }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            visible: !!reglages.stockage
            Repeater {
                model: reglages.stockage ? reglages.stockage.dossiers.filter(x => x.taille > 50e6).slice(0, 5).concat(reglages.stockage.caches > 100e6 ? [{ nom: Langue.t("Caches"), taille: reglages.stockage.caches }] : []) : []
                delegate: Rectangle {
                    required property var modelData
                    implicitWidth: texteDossier.implicitWidth + 18
                    implicitHeight: 24
                    radius: 12
                    color: Theme.voile(0.07)
                    Text {
                        id: texteDossier
                        anchors.centerIn: parent
                        text: parent.modelData.nom + " · " + reglages.octets(parent.modelData.taille)
                        color: Theme.texte; font.family: Theme.police; font.pixelSize: 12
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                Layout.fillWidth: true
                text: reglages.stockage ? reglages.octets(reglages.stockage.libre) + Langue.t(" libres") : ""
                color: reglages.stockage && reglages.stockage.libre < 6e9 ? Theme.accentTexte : Theme.discret
                font.family: Theme.police; font.pixelSize: 12
            }
            Bouton {
                texte: Langue.t("Libérer de la place")
                onClic: reglages.agir(["nettoyer"], () => { reglages.message = Langue.t("Caches vidés."); reglages.lireStockage(); }, () => reglages.message = Langue.t("Nettoyage interrompu."))
            }
            Bouton {
                texte: Langue.t("Analyser")
                // Baobab (anneaux à la Scanner, corbeille, autres disques) ouvert
                // directement sur le dossier personnel, sans l'écran de choix
                onClic: { Quickshell.execDetached([Foyer.lanceur, "--", "baobab", Quickshell.env("HOME")]); reglages.fermer(); }
            }
        }
    }
    // Entretien du SSD : TRIM à travers le chiffrement (seulement si le disque
    // système est chiffré ; sinon il marche déjà). Dans un terminal : il faut
    // la phrase du disque.
    Carte {
        id: carteTrim
        Layout.fillWidth: true
        readonly property var trim: reglages.etat.trim || ({ chiffre: false })
        visible: trim.chiffre === true
        LigneInter {
            titre: Langue.t("Entretien du SSD (TRIM)")
            aide: Langue.t("Garde le SSD rapide et limite son usure. Aucune perte de données ni de vitesse. Contrepartie : disque en main, on voit quelles zones sont vides, pas leur contenu. Demande la phrase du disque.")
            actif: carteTrim.trim.actif === true
            onBascule: v => reglages.terminalGarde(Langue.t("Entretien du SSD"), ["foyer", "trim", v ? "oui" : "non"])
        }
    }
}
