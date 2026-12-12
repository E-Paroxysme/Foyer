// Géré par Foyer. Réglages › Écrans. Les données et les actions sont dans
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
        visible: reglages.lumDispo
        RowLayout {
            Layout.fillWidth: true
            Text { text: Langue.t("Luminosité"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
            Text { text: reglages.lum + " %"; color: Theme.discret; font.family: Theme.police; font.pixelSize: 13 }
        }
        Curseur {
            Layout.fillWidth: true
            de: 5; a: 100
            valeur: reglages.lum
            onDeplace: v => { reglages.lum = v; lumDelai.restart(); }
            onLache: v => { reglages.lum = v; lumDelai.restart(); }
            Timer {
                id: lumDelai
                interval: 120
                onTriggered: reglages.agir(["luminosite", reglages.lum])
            }
        }
    }
    // ScreenPad (écran du pavé tactile des Zenbook) : luminosité, 0 % = éteint
    Carte {
        Layout.fillWidth: true
        visible: reglages.screenpad >= 0
        RowLayout {
            Layout.fillWidth: true
            Text { text: Langue.t("ScreenPad (écran du pavé tactile)"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
            Text { text: reglages.screenpad > 0 ? reglages.screenpad + " %" : Langue.t("éteint"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 13 }
        }
        Curseur {
            Layout.fillWidth: true
            de: 0; a: 100
            valeur: Math.max(0, reglages.screenpad)
            onDeplace: v => { reglages.screenpad = v; spDelai.restart(); }
            onLache: v => { reglages.screenpad = v; spDelai.restart(); }
            Timer {
                id: spDelai
                interval: 150
                onTriggered: reglages.agir(["luminosite", "screenpad", reglages.screenpad])
            }
        }
    }
    Carte {
        Layout.fillWidth: true
        LigneSegments {
            titre: Langue.t("Éclairage nocturne")
            choix: [{ nom: Langue.t("Non"), valeur: "non" }, { nom: Langue.t("Le soir"), valeur: "soir" }, { nom: Langue.t("Toujours"), valeur: "toujours" }]
            valeur: reglages.r("nuit.mode", "non")
            onChoisi: v => reglages.changerNuit("mode", v)
        }
        Text {
            visible: reglages.r("nuit.mode", "non") === "soir"
            text: Langue.t("De ") + reglages.r("nuit.debut", "21:00") + Langue.t(" à ") + reglages.r("nuit.fin", "07:00")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
        }
        ColumnLayout {
            visible: reglages.r("nuit.mode", "non") !== "non"
            Layout.fillWidth: true
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                Text { text: Langue.t("Intensité"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 13; Layout.fillWidth: true }
                Text { text: reglages.r("nuit.temperature", 4500) + Langue.t(" K"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12 }
            }
            // Curseur inversé : à droite = plus chaud (température plus basse)
            Curseur {
                Layout.fillWidth: true
                de: 0; a: 3500; pas: 100
                valeur: 6000 - reglages.r("nuit.temperature", 4500)
                onLache: v => reglages.changerNuit("temperature", 6000 - v)
            }
        }
    }
    Carte {
        Layout.fillWidth: true
        LigneSegments {
            titre: Langue.t("Taille de l'affichage")
            choix: [{ nom: Langue.t("Auto"), valeur: "auto" }, { nom: "100 %", valeur: 1 }, { nom: "125 %", valeur: 1.25 }, { nom: "150 %", valeur: 1.5 }, { nom: "200 %", valeur: 2 }]
            valeur: reglages.r("ecran.echelle", "auto")
            onChoisi: v => reglages.agir(["entrees", "echelle=" + v], () => reglages.lireEtat())
        }
    }
    Etiquette { texte: reglages.ecrans.length > 1 ? reglages.ecrans.length + Langue.t(" écrans branchés") : Langue.t("Écran"); Layout.topMargin: 4 }
    Repeater {
        model: reglages.ecrans
        delegate: Carte {
            id: carteEcran
            required property var modelData
            readonly property var reg: modelData.reglage || {}
            readonly property string principal: (reglages.ecrans.find(e => e.interne) || reglages.ecrans[0] || {}).nom || ""
            Layout.fillWidth: true
            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: (carteEcran.modelData.interne ? Langue.t("Écran du portable") : (carteEcran.modelData.description || carteEcran.modelData.nom))
                        color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; font.weight: Font.Medium
                    }
                    Text {
                        text: carteEcran.modelData.nom + " · " + carteEcran.modelData.largeur + "×" + carteEcran.modelData.hauteur + " · " + carteEcran.modelData.frequence + " Hz"
                        color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                    }
                }
                Interrupteur {
                    visible: reglages.ecrans.length > 1
                    actif: carteEcran.modelData.actif
                    onBascule: v => reglages.changerEcran(carteEcran.modelData.nom, ["actif=" + (v ? 1 : 0)])
                }
            }
            LigneSegments {
                visible: !carteEcran.modelData.interne && reglages.ecrans.length > 1
                titre: Langue.t("Place")
                choix: [{ nom: Langue.t("À gauche"), valeur: "auto-left" }, { nom: Langue.t("À droite"), valeur: "auto-right" }, { nom: Langue.t("Au-dessus"), valeur: "auto-up" }, { nom: Langue.t("Recopie"), valeur: "recopie" }]
                valeur: carteEcran.reg.recopie ? "recopie" : (carteEcran.reg.position || "auto-right")
                onChoisi: v => reglages.changerEcran(carteEcran.modelData.nom, v === "recopie" ? ["recopie=" + carteEcran.principal] : ["recopie=", "position=" + v])
            }
            ColumnLayout {
                Layout.fillWidth: true
                visible: carteEcran.modelData.modes.length > 1
                spacing: 6
                Text { text: Langue.t("Résolution"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: carteEcran.modelData.modes
                        delegate: Bouton {
                            required property var modelData
                            readonly property string actuel: carteEcran.reg.mode || (carteEcran.modelData.largeur + "x" + carteEcran.modelData.hauteur + "@" + carteEcran.modelData.frequence)
                            texte: modelData.replace("x", "×").replace("@", " · ") + " Hz"
                            plein: modelData === actuel
                            onClic: reglages.changerEcran(carteEcran.modelData.nom, ["mode=" + modelData])
                        }
                    }
                }
            }
            LigneSegments {
                titre: Langue.t("Orientation")
                choix: [{ nom: Langue.t("Normale"), valeur: 0 }, { nom: "90°", valeur: 1 }, { nom: "180°", valeur: 2 }, { nom: "270°", valeur: 3 }]
                valeur: carteEcran.reg.rotation !== undefined ? carteEcran.reg.rotation : carteEcran.modelData.rotation
                onChoisi: v => reglages.changerEcran(carteEcran.modelData.nom, ["rotation=" + v])
            }
        }
    }
    Text {
        visible: reglages.ecrans.length <= 1
        Layout.fillWidth: true
        text: Langue.t("Branche un vidéoprojecteur ou un second écran : il apparaîtra ici (recopie ou extension).")
        color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
        wrapMode: Text.Wrap
    }
}
