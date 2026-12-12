// Géré par Foyer. Réglages › Énergie. Les données et les actions sont dans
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
    spacing: 12
    Carte {
        Layout.fillWidth: true
        LigneInter {
            titre: Langue.t("Rester éveillé")
            aide: reglages.pastille && reglages.pastille.presentation ? Langue.t("Déjà bloqué : mode présentation (écran externe branché)") : Langue.t("Bloque la veille et l'extinction de l'écran jusqu'à ce que tu le coupes")
            actif: !!(reglages.pastille && reglages.pastille.eveille)
            onBascule: v => { if (reglages.pastille) reglages.pastille.eveille = v; }
        }
    }
    Carte {
        Layout.fillWidth: true
        LigneSegments {
            titre: Langue.t("Éteindre l'écran après")
            choix: [{ nom: "2 min", valeur: 120 }, { nom: "5 min", valeur: 300 }, { nom: "10 min", valeur: 600 }, { nom: Langue.t("Jamais"), valeur: 0 }]
            valeur: reglages.r("veille.ecran", 300)
            onChoisi: v => reglages.changerVeille("ecran", v)
        }
        LigneSegments {
            titre: Langue.t("Verrouiller après")
            choix: [{ nom: "5 min", valeur: 300 }, { nom: "10 min", valeur: 600 }, { nom: "30 min", valeur: 1800 }, { nom: Langue.t("Jamais"), valeur: 0 }]
            valeur: reglages.r("veille.verrou", 600)
            onChoisi: v => reglages.changerVeille("verrou", v)
        }
        LigneSegments {
            titre: Langue.t("Mise en veille après")
            choix: [{ nom: "10 min", valeur: 600 }, { nom: "20 min", valeur: 1200 }, { nom: "1 h", valeur: 3600 }, { nom: Langue.t("Jamais"), valeur: 0 }]
            valeur: reglages.r("veille.suspension", 1200)
            onChoisi: v => reglages.changerVeille("suspension", v)
        }
    }
    Carte {
        Layout.fillWidth: true
        LigneSegments {
            titre: Langue.t("Quand on ferme le capot")
            choix: [{ nom: Langue.t("Veille"), valeur: "veille" }, { nom: Langue.t("Verrouiller"), valeur: "verrou" }, { nom: Langue.t("Rien"), valeur: "rien" }]
            valeur: reglages.energieEtat.capot
            onChoisi: v => reglages.agir(["capot", v], () => reglages.lireEnergie(), Langue.t("Réglage du capot non appliqué (mot de passe refusé ?)."))
        }
        LigneSegments {
            visible: (reglages.etat.energie || "") !== ""
            titre: Langue.t("Mode d'énergie")
            choix: [{ nom: Langue.t("Économie"), valeur: "power-saver" }, { nom: Langue.t("Équilibré"), valeur: "balanced" }, { nom: Langue.t("Performance"), valeur: "performance" }]
            valeur: reglages.etat.energie || ""
            onChoisi: v => reglages.agir(["energie", v], () => reglages.lireEtat(), Langue.t("Ce mode n'est pas disponible sur cet ordinateur."))
        }
        LigneInter {
            visible: reglages.energieEtat.limiteDisponible
            titre: Langue.t("Préserver la batterie")
            aide: Langue.t("Arrête la charge à 80 % (le mot de passe est demandé)")
            actif: reglages.energieEtat.limite !== null && reglages.energieEtat.limite < 100
            onBascule: v => reglages.agir(["limite-charge", v ? 80 : 100], () => reglages.lireEnergie(), Langue.t("Limite de charge non appliquée."))
        }
    }
    Carte {
        Layout.fillWidth: true
        visible: reglages.batterie && reglages.batterie.isLaptopBattery
        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                readonly property var b: reglages.batterie
                text: b ? Langue.t("Batterie · ") + Math.round(b.percentage * 100) + " %" + (b.timeToEmpty > 0 ? Langue.t(" · environ ") + Math.floor(b.timeToEmpty / 3600) + " h " + String(Math.floor((b.timeToEmpty % 3600) / 60)).padStart(2, "0") : (b.timeToFull > 0 ? Langue.t(" · en charge") : "")) : ""
                color: Theme.texte; font.family: Theme.police; font.pixelSize: 14
            }
            Rectangle {
                implicitWidth: 120
                implicitHeight: 8
                radius: 4
                color: Theme.voile(0.12)
                Rectangle {
                    width: parent.width * (reglages.batterie ? reglages.batterie.percentage : 0)
                    height: parent.height
                    radius: 4
                    color: Theme.accent
                }
            }
        }
    }
}
