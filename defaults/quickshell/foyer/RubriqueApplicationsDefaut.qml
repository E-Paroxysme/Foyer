// Géré par Foyer. Réglages › Applications par défaut. Les données et les actions sont dans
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
    id: colDefauts
    spacing: 6
    property string ouvert: ""
    readonly property var genres: [
        { cle: "navigateur", nom: Langue.t("Navigateur web"), cat: ["WebBrowser"] },
        { cle: "courriel", nom: Langue.t("Courriel"), cat: ["Email"] },
        { cle: "fichiers", nom: Langue.t("Fichiers"), cat: ["FileManager"] },
        { cle: "pdf", nom: Langue.t("Documents PDF"), cat: ["Viewer", "Office"] },
        { cle: "images", nom: Langue.t("Images"), cat: ["Graphics", "Viewer"] },
        { cle: "musique", nom: Langue.t("Musique"), cat: ["Audio", "Music"] },
        { cle: "video", nom: Langue.t("Vidéos"), cat: ["Video"] }
    ]
    Etiquette { texte: Langue.t("Par défaut") }
    Repeater {
        model: colDefauts.genres
        delegate: Rectangle {
            id: genre
            required property var modelData
            readonly property bool deplie: colDefauts.ouvert === modelData.cle
            readonly property var candidats: DesktopEntries.applications.values.filter(e => !e.noDisplay && (e.categories || []).some(c => genre.modelData.cat.includes(c)))
            Layout.fillWidth: true
            implicitHeight: 46 + (deplie ? choixApps.implicitHeight + 8 : 0)
            radius: 14
            color: Theme.plaque(deplie ? 0.07 : 0.045)
            border.width: Theme.retro ? 1 : 0; border.color: Theme.moduleBord
            RowLayout {
                x: 14; width: parent.width - 28; height: 46
                Text { text: genre.modelData.nom; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
                Text {
                    text: reglages.nomAppli(reglages.etat.defauts ? reglages.etat.defauts[genre.modelData.cle] : "")
                    color: Theme.discret; font.family: Theme.police; font.pixelSize: 13
                }
                Text { text: genre.deplie ? "⌃" : "⌄"; color: Theme.discret; font.pixelSize: 13 }
            }
            MouseArea {
                width: parent.width; height: 46
                cursorShape: Qt.PointingHandCursor
                onClicked: colDefauts.ouvert = genre.deplie ? "" : genre.modelData.cle
            }
            Flow {
                id: choixApps
                visible: genre.deplie
                x: 14; y: 46; width: parent.width - 28
                spacing: 6
                Repeater {
                    model: genre.candidats
                    delegate: Bouton {
                        required property var modelData
                        texte: modelData.name
                        onClic: {
                            colDefauts.ouvert = "";
                            reglages.agir(["defaut", genre.modelData.cle, modelData.id + ".desktop"], () => reglages.lireEtat());
                        }
                    }
                }
                Text {
                    visible: genre.candidats.length === 0
                    text: Langue.t("Aucune application installée pour ça.")
                    color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
                }
            }
        }
    }

    Etiquette { texte: Langue.t("Au démarrage de la session"); Layout.topMargin: 10 }
    Text {
        visible: reglages.demarrage.length === 0
        text: Langue.t("Aucune application ne s'ouvre toute seule.")
        color: Theme.discret; font.family: Theme.police; font.pixelSize: 13
    }
    Repeater {
        model: reglages.demarrage
        delegate: Rectangle {
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 44
            radius: 14
            color: Theme.plaque(0.045)
            border.width: Theme.retro ? 1 : 0; border.color: Theme.moduleBord
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 8
                Text { text: parent.parent.modelData.nom; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
                Bouton {
                    texte: Langue.t("Retirer")
                    onClic: reglages.agir(["demarrage", "retirer", parent.parent.modelData.id], () => reglages.lireDemarrage())
                }
            }
        }
    }
    ColumnLayout {
        id: ajoutDemarrage
        Layout.fillWidth: true
        spacing: 6
        property bool ouvert: false
        Bouton { texte: ajoutDemarrage.ouvert ? Langue.t("Fermer la liste") : Langue.t("+ Ouvrir une application au démarrage"); onClic: ajoutDemarrage.ouvert = !ajoutDemarrage.ouvert }
        Flow {
            visible: ajoutDemarrage.ouvert
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: ajoutDemarrage.ouvert ? DesktopEntries.applications.values.filter(e => !e.noDisplay && !reglages.demarrage.some(d => d.id === e.id)).sort((x, y) => x.name.localeCompare(y.name)) : []
                delegate: Bouton {
                    required property var modelData
                    texte: modelData.name
                    onClic: { ajoutDemarrage.ouvert = false; reglages.agir(["demarrage", "ajouter", modelData.id], () => reglages.lireDemarrage(), Langue.t("Impossible d'ajouter cette application.")); }
                }
            }
        }
    }

    // --- Applis web : un site dans sa propre fenêtre, comme une appli ---
    Etiquette { texte: Langue.t("Applis web"); Layout.topMargin: 10 }
    Text {
        Layout.fillWidth: true
        text: Langue.t("Un site (messagerie, Office, outil de travail…) ouvert dans sa propre fenêtre, sans onglets ni barre d'adresse, avec son icône dans le hub, la recherche et Alt+Tab. Sa connexion est gardée à part de ton navigateur.")
        wrapMode: Text.WordWrap
        color: Theme.discret
        font.family: Theme.police
        font.pixelSize: 12
    }
    Repeater {
        model: reglages.webapps
        delegate: Carte {
            required property var modelData
            Layout.fillWidth: true
            Ligne {
                titre: modelData.nom
                valeur: modelData.url.replace(/^https?:\/\//, "").replace(/\/$/, "")
                bouton: Langue.t("Retirer")
                onAction: reglages.agirCmd([reglages.outilWeb, "retirer", modelData.id], () => reglages.lireWebapps())
            }
        }
    }
    Carte {
        id: ajoutWeb
        Layout.fillWidth: true
        property string aide: Langue.t("Choisis un modèle ou tape un nom et une adresse")
        Flow {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: reglages.modelesWeb
                delegate: Bouton {
                    required property var modelData
                    texte: modelData.nom
                    onClic: {
                        champNomWeb.text = modelData.nom;
                        champUrlWeb.text = modelData.url;
                        ajoutWeb.aide = Langue.t(modelData.aide);
                        champUrlWeb.forceActiveFocus();
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            ChampWeb { id: champNomWeb; Layout.preferredWidth: 150; indication: Langue.t("Nom") }
            ChampWeb { id: champUrlWeb; Layout.fillWidth: true; indication: Langue.t("Adresse (https://…)") }
            Bouton {
                texte: Langue.t("Ajouter")
                plein: champNomWeb.text.trim() !== "" && champUrlWeb.text.trim() !== ""
                onClic: {
                    if (champNomWeb.text.trim() === "" || champUrlWeb.text.trim() === "")
                        return;
                    reglages.agirCmd([reglages.outilWeb, "ajouter", champNomWeb.text.trim(), champUrlWeb.text.trim()], () => reglages.lireWebapps());
                    champNomWeb.text = "";
                    champUrlWeb.text = "";
                    ajoutWeb.aide = Langue.t("Ajoutée : elle apparaît dans la recherche du hub.");
                }
            }
        }
        Text {
            Layout.fillWidth: true
            text: ajoutWeb.aide
            wrapMode: Text.WordWrap
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 12
        }
    }
}
