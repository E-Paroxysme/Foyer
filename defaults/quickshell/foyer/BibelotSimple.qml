// Géré par Foyer. Bibelot perso sans QML (docs/BIBELOTS.md) : une commande ou un
// texte, que Foyer dessine selon le thème. Première ligne en grand, la suite en
// petit ; « liste » : une ligne par élément ; « jauge » : la première est un nombre
// de 0 à 100.
import QtQuick

SocleBibelot {
    id: moi
    required property var fiche
    property var lignes: String(fiche.texte || "").split("\n").filter(l => l !== "")
    property string panne: fiche.erreur || (fiche.code && !fiche.autorise ? Langue.t("À autoriser dans Réglages › Hub et bureaux") : "")
    readonly property string premiere: lignes[0] || "…"
    readonly property string suite: lignes.slice(1).join(" ")
    readonly property string genre: fiche.affichage || "valeur"
    readonly property real niveau: Math.max(0, Math.min(1, (parseFloat(premiere.replace(",", ".")) || 0) / 100))
    titre: fiche.nom
    detail: genre === "jauge" && panne === "" ? Math.round(niveau * 100) + " %" : ""

    Commande {
        nom: moi.fiche.nom
        commande: ["sh", "-c", moi.fiche.commande || "true"]
        actif: !!moi.fiche.commande
        auDemarrage: true
        intervalle: moi.fiche.toutes * 1000
        format: "lignes"
        onResultat: l => { moi.lignes = Array.from(l).slice(0, 50); moi.panne = ""; }
        onEchec: r => moi.panne = r
    }
    Text {
        visible: moi.panne !== ""
        anchors.fill: parent
        text: moi.panne
        wrapMode: Text.Wrap
        elide: Text.ElideRight
        color: Theme.alerte
        font.family: Theme.police
        font.pixelSize: 12
    }
    Column {
        visible: moi.panne === "" && moi.genre === "valeur"
        width: parent.width
        anchors.verticalCenter: parent.verticalCenter
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: moi.premiere
            color: Theme.encreModule
            font.family: Theme.police
            font.pixelSize: Math.max(20, Math.min(72, moi.height * 0.32, moi.width * 1.5 / Math.max(3, moi.premiere.length)))
            font.weight: Font.DemiBold
        }
        Text { visible: moi.suite !== ""; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: moi.suite; color: Theme.paleModule; font.family: Theme.police; font.pixelSize: 12 }
    }
    Afficheur {
        visible: moi.panne === "" && moi.genre === "afficheur"
        width: parent.width
        height: Theme.retro ? Math.min(parent.height, 92) : implicitHeight
        anchors.verticalCenter: parent.verticalCenter
        grand: moi.premiere
        petit: moi.suite
        tailleGrand: 30
    }
    Column {
        visible: moi.panne === "" && moi.genre === "jauge"
        width: parent.width
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Rectangle {
            width: parent.width
            height: Theme.retro ? 26 : 10
            radius: Theme.retro ? 6 : 5
            color: Theme.retro ? Theme.ecranLed : Theme.voile(0.12)
            Rectangle { visible: !Theme.retro; width: Math.max(height, parent.width * moi.niveau); height: parent.height; radius: 5; color: Theme.accent }
            Bargraphe { visible: Theme.retro; anchors.fill: parent; anchors.margins: 6; valeur: moi.niveau; segments: Math.round(width / 11) }
        }
        Text { visible: moi.suite !== ""; width: parent.width; elide: Text.ElideRight; text: moi.suite; color: Theme.paleModule; font.family: Theme.police; font.pixelSize: 12 }
    }
    ListView {
        visible: moi.panne === "" && moi.genre === "liste"
        anchors.fill: parent
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        model: moi.genre === "liste" ? moi.lignes : []
        delegate: Item {
            required property string modelData
            width: ListView.view.width
            height: 28
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.bordModule }
            Text { anchors.fill: parent; verticalAlignment: Text.AlignVCenter; elide: Text.ElideMiddle; textFormat: Text.PlainText; text: parent.modelData; color: Theme.encreModule; font.family: Theme.policeDonnees; font.pixelSize: 12 }
        }
    }
    MouseArea {
        anchors.fill: parent
        enabled: !!moi.fiche.clic
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: lancer.lancer()
    }
    Commande {
        id: lancer
        nom: moi.fiche.nom
        format: "texte"
        // Détachée : ce qu'elle ouvre survit au bibelot
        commande: /^https?:\/\//.test(moi.fiche.clic || "") ? ["xdg-open", moi.fiche.clic] : ["sh", "-c", "(" + (moi.fiche.clic || "true") + "\n) >/dev/null 2>&1 &"]
    }
}
