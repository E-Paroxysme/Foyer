// Géré par Foyer. Réglages › Hub et bureaux › « Bibelots » : ranger le bureau,
// créer un bibelot, en installer un partagé, autoriser son code.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Carte {
    id: carte
    required property var reglages
    property string message: ""
    property bool erreur: false
    property string genre: "valeur"
    Commande {
        id: outil
        nom: "bibelots"
        format: "texte"
        delai: 150000
        property var suite: null
        onResultat: t => { carte.message = ""; if (suite) suite(t.trim()); }
        onEchec: r => { carte.message = r; carte.erreur = true; }
        function faire(args, apres) {
            suite = apres || null;
            commande = [Bureau.outil].concat(args);
            carte.erreur = false;
            lancer();
        }
    }
    Component.onCompleted: Bureau.recharger()       // fichiers modifiés depuis
    Etiquette { texte: Langue.t("Bibelots du bureau") }
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Text {
            Layout.fillWidth: true
            text: Langue.t("Les petits objets posés sur le fond d'écran : piles, éphéméride, carnet, chapitres, horloge, et les tiens. Clic droit sur l'un d'eux pour les ranger.")
            wrapMode: Text.Wrap
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 12
        }
        Bouton { texte: Langue.t("Ranger le bureau"); plein: true; implicitHeight: 32; onClic: { reglages.fermer(); Bureau.ranger = true; } }
    }
    // Les tiens
    Repeater {
        model: Bureau.perso
        delegate: RowLayout {
            id: rang
            required property var modelData
            Layout.fillWidth: true
            spacing: 10
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: rang.modelData.nom; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: rang.modelData.erreur ? rang.modelData.erreur : (rang.modelData.code && !rang.modelData.autorise ? Langue.t("Il contient du code : lis-le avant de l'autoriser.") : rang.modelData.description)
                    visible: text !== ""
                    color: rang.modelData.erreur ? Theme.alerte : Theme.discret
                    font.family: Theme.police
                    font.pixelSize: 12
                }
            }
            Bouton { visible: rang.modelData.code && !rang.modelData.autorise; texte: Langue.t("Autoriser"); onClic: outil.faire(["autoriser", rang.modelData.id]) }
            Bouton { texte: Langue.t("Modifier"); onClic: { Quickshell.execDetached(["xdg-open", rang.modelData.dossier]); reglages.fermer(); } }
            Bouton {
                property bool arme: false
                texte: arme ? Langue.t("Sûr ?") : Langue.t("Supprimer")
                onClic: { if (arme) outil.faire(["supprimer", rang.modelData.id]); arme = !arme; }
            }
        }
    }
    Bouton { visible: Bureau.perso.length > 0; texte: Langue.t("Relire mes fichiers"); onClic: Bureau.recharger() }
    Etiquette { texte: Langue.t("Créer un bibelot"); Layout.topMargin: 6 }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        ChampWeb { id: nom; Layout.fillWidth: true; indication: Langue.t("Son nom"); onAccepted: creer.clic() }
        Bouton {
            id: creer
            texte: Langue.t("Créer")
            onClic: if (nom.text.trim() !== "") outil.faire(["nouveau", nom.text.trim(), carte.genre], d => { nom.text = ""; Quickshell.execDetached(["xdg-open", d]); reglages.fermer(); })
        }
    }
    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: [["valeur", Langue.t("Un chiffre")], ["afficheur", Langue.t("Un afficheur")], ["liste", Langue.t("Une liste")], ["jauge", Langue.t("Une jauge")], ["qml", Langue.t("Libre (QML)")]]
            delegate: Pilule { required property var modelData; libelle: modelData[1]; actif: carte.genre === modelData[0]; onClic: carte.genre = modelData[0] }
        }
    }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: carte.genre === "qml" ? Langue.t("Un fichier Bibelot.qml à dessiner toi-même. Guide : docs/BIBELOTS.md.") : Langue.t("Tu écris une commande dans bibelot.json, Foyer dessine le résultat aux couleurs du thème. Le modèle marche déjà : change-le.")
        color: Theme.discret
        font.family: Theme.police
        font.pixelSize: 12
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        ChampWeb { id: lien; Layout.fillWidth: true; indication: Langue.t("Installer : lien git d'un bibelot partagé"); onAccepted: installer.clic() }
        Bouton { id: installer; texte: Langue.t("Installer"); onClic: if (lien.text.trim() !== "") outil.faire(["installer", lien.text.trim()], () => lien.text = "") }
    }
    Text { visible: carte.message !== ""; Layout.fillWidth: true; wrapMode: Text.Wrap; text: carte.message; color: Theme.alerte; font.family: Theme.police; font.pixelSize: 12 }
}
