// Géré par Foyer. Réglages › Hub et bureaux. Les données et les actions sont dans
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
        Etiquette { texte: Langue.t("Disposition du hub") }
        RowLayout {
            Layout.fillWidth: true
            spacing: 16
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 10
                LigneSegments {
                    titre: Langue.t("En-tête")
                    choix: [{ nom: Langue.t("Compacte"), valeur: "compacte" }, { nom: Langue.t("Ligne"), valeur: "ligne" }, { nom: Langue.t("Centrée"), valeur: "centree" }]
                    valeur: reglages.disposition.entete || "compacte"
                    onChoisi: v => reglages.changerDisposition("entete", v)
                }
                LigneSegments {
                    titre: Langue.t("Fenêtres")
                    choix: [{ nom: Langue.t("Titres"), valeur: "titres" }, { nom: Langue.t("Segments"), valeur: "segments" }, { nom: Langue.t("Badges"), valeur: "badges" }]
                    valeur: reglages.disposition.bureaux || "titres"
                    onChoisi: v => reglages.changerDisposition("bureaux", v)
                }
                LigneSegments {
                    titre: Langue.t("Égaliseur")
                    choix: [{ nom: Langue.t("Colonnes"), valeur: "colonnes" }, { nom: Langue.t("Aucun"), valeur: "aucun" }]
                    valeur: reglages.disposition.visualiseur || "colonnes"
                    onChoisi: v => reglages.changerDisposition("visualiseur", v)
                }
                LigneInter {
                    titre: Langue.t("Lecteur de musique")
                    aide: ""
                    actif: !reglages.disposition.widgets || reglages.disposition.widgets.musique !== false
                    onBascule: v => reglages.changerDisposition("widgets.musique", v ? 1 : 0)
                }
                LigneInter {
                    titre: Langue.t("Fenêtres ouvertes")
                    aide: ""
                    actif: !reglages.disposition.widgets || reglages.disposition.widgets.fenetres !== false
                    onBascule: v => reglages.changerDisposition("widgets.fenetres", v ? 1 : 0)
                }
                // Le reste (modules côte à côte, tailles, position) : mode édition
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    spacing: 10
                    Bouton {
                        texte: Langue.t("Modifier le hub…")
                        plein: true
                        onClic: Quickshell.execDetached(["qs", "-c", "foyer", "ipc", "call", "hub", "modifier"])
                    }
                    Text {
                        Layout.fillWidth: true
                        text: Langue.t("Glisser les modules, tailles, position (Super+Maj+E)")
                        wrapMode: Text.WordWrap
                        color: Theme.discret
                        font.family: Theme.police
                        font.pixelSize: 12
                    }
                }
            }
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                spacing: 6
                Etiquette { texte: Langue.t("Aperçu") }
                ApercuHub {
                    entete: reglages.disposition.entete || "compacte"
                    bureaux: reglages.disposition.bureaux || "titres"
                    egaliseur: (reglages.disposition.visualiseur || "colonnes") === "colonnes"
                    musique: !reglages.disposition.widgets || reglages.disposition.widgets.musique !== false
                    fenetres: !reglages.disposition.widgets || reglages.disposition.widgets.fenetres !== false
                }
            }
        }
    }
    Carte {
        Layout.fillWidth: true
        Etiquette { texte: Langue.t("Bureaux") }
        LigneSegments {
            titre: Langue.t("Fenêtres des bureaux")
            aide: Langue.t("Mode par défaut ; chaque bureau se change dans le hub ou avec Super+T")
            choix: [{ nom: Langue.t("Tuiles"), valeur: "tuiles" }, { nom: Langue.t("Flottantes"), valeur: "flottant" }]
            valeur: reglages.modeBureaux
            onChoisi: v => {
                reglages.modeBureaux = v;
                Quickshell.execDetached([Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-bureaux", "defaut", v]);
            }
        }
    }
    // Sur le bureau : nouveaux chapitres (bin/foyer-chapitres)
    ChapitresDonnees { id: chapitresR }
    Carte {
        Layout.fillWidth: true
        Etiquette { texte: Langue.t("Sur le bureau") }
        LigneInter {
            titre: Langue.t("Nouveaux chapitres (Scan-Manga)")
            aide: Langue.t("Une carte sur le bureau et un module du hub ; clic droit sur la carte pour choisir tes séries")
            actif: chapitresR.reglages.actif === true
            onBascule: v => chapitresR.action(["activer", v ? "oui" : "non"])
        }
        LigneInter {
            visible: chapitresR.reglages.actif === true
            titre: Langue.t("Carte sur le bureau")
            actif: chapitresR.reglages.carte !== false
            onBascule: v => chapitresR.action(["carte", v ? "oui" : "non"])
        }
    }
}
