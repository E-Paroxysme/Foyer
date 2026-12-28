// Géré par Foyer. Bibelot « Éphéméride » : bloc à feuilles avec la date, et le
// prochain rendez-vous (bin/foyer-agenda prochain). Petit : la date et l'heure
// du rendez-vous. Clic : le calendrier du hub.
import QtQuick
import Quickshell

SocleBibelot {
    id: moi
    property var prochain: null
    property int demain: 0
    property date maintenant: new Date()
    readonly property var loc: Qt.locale(Langue.locale)
    readonly property bool large: width >= 270
    readonly property bool pied: height >= 185
    marge: large ? 16 : 0

    readonly property string heure: !prochain ? "" : (prochain.journee ? Langue.t("journée") : prochain.debut)
    readonly property string quand: {
        if (!prochain)
            return "";
        const p = prochain.date.split("-").map(Number), jour = new Date(p[0], p[1] - 1, p[2]);
        const auj = new Date(maintenant.getFullYear(), maintenant.getMonth(), maintenant.getDate());
        const j = Math.round((jour - auj) / 86400000);
        if (j <= 0 && !prochain.journee) {
            const h = prochain.debut.split(":").map(Number);
            const m = h[0] * 60 + h[1] - maintenant.getHours() * 60 - maintenant.getMinutes();
            return m <= 0 ? Langue.t("maintenant") : Langue.t("dans ") + (m >= 60 ? Math.floor(m / 60) + " h " + String(m % 60).padStart(2, "0") : m + " min");
        }
        return j <= 0 ? Langue.t("aujourd'hui") : (j === 1 ? Langue.t("demain") : jour.toLocaleDateString(loc, "dddd d MMMM"));
    }

    Commande {
        id: lecture
        nom: "éphéméride"
        commande: [Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-agenda", "prochain"]
        intervalle: 300000
        auDemarrage: true
        onResultat: d => {
            moi.prochain = d.prochain || null;
            moi.demain = d.demain || 0;
        }
    }
    Timer {
        interval: 20000
        repeat: true
        running: true
        onTriggered: {
            const avant = moi.quand;
            moi.maintenant = new Date();
            if (moi.quand !== avant && moi.quand === Langue.t("maintenant"))
                lecture.lancer();
        }
    }
    // Agrafes du bloc
    Row {
        visible: Theme.retro && moi.large
        parent: moi
        anchors.horizontalCenter: parent.horizontalCenter
        y: -1
        spacing: (moi.width - 150) / 3
        Repeater { model: 4; delegate: Rectangle { width: 9; height: 20; radius: 5; color: Theme.toucheSombre } }
    }
    // La feuille du jour
    Rectangle {
        id: feuille
        y: moi.large && Theme.retro ? 12 : 0
        width: moi.large ? Math.min(118, parent.width * 0.38) : parent.width
        height: moi.large ? Math.min(parent.height - y - (moi.pied ? 34 : 0), 136) : parent.height
        radius: moi.large ? 8 : (Theme.retro ? 18 : Theme.arrondiCarte)
        color: moi.large ? (Theme.retro ? Theme.toucheHaut : Theme.voile(0.06)) : "transparent"
        border.width: moi.large && Theme.retro ? 1 : 0
        border.color: Theme.toucheBord
        clip: true
        Rectangle {
            id: bandeau
            width: parent.width
            height: 26
            topLeftRadius: parent.radius
            topRightRadius: parent.radius
            color: Theme.accent
            Text { anchors.centerIn: parent; text: moi.maintenant.toLocaleDateString(moi.loc, "dddd").toUpperCase(); color: Theme.surAccent; font.family: Theme.police; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: 1.6 }
        }
        Text {
            id: chiffre
            anchors { horizontalCenter: parent.horizontalCenter; top: bandeau.bottom; bottom: mois.top }
            verticalAlignment: Text.AlignVCenter
            text: moi.maintenant.getDate()
            color: Theme.encreModule
            font.family: Theme.police
            font.pixelSize: Math.max(24, Math.min(76, parent.height * 0.5))
            font.weight: Font.DemiBold
            font.letterSpacing: -2
        }
        Text {
            id: mois
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: moi.large ? 9 : 12 }
            // Petit : l'heure du rendez-vous du jour, sinon le mois
            readonly property bool rdv: !moi.large && moi.heure !== "" && (moi.quand.indexOf(Langue.t("dans ")) === 0 || moi.quand === Langue.t("maintenant"))
            text: rdv ? "● " + moi.heure : moi.maintenant.toLocaleDateString(moi.loc, "MMMM").toUpperCase()
            color: rdv ? Theme.accentTexte : Theme.paleModule
            font.family: Theme.police
            font.pixelSize: 11
            font.weight: Font.DemiBold
            font.letterSpacing: 1.4
        }
    }
    // Le prochain rendez-vous
    Column {
        visible: moi.large
        anchors { left: feuille.right; leftMargin: 14; right: parent.right; verticalCenter: feuille.verticalCenter }
        spacing: 7
        Text { text: Theme.retro ? Langue.t("Prochain").toUpperCase() : Langue.t("Prochain"); color: Theme.paleModule; font.family: Theme.police; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: Theme.retro ? 1.6 : 0 }
        Afficheur {
            width: parent.width
            grand: moi.prochain ? moi.heure : "--:--"
            petit: moi.prochain ? moi.prochain.titre : Langue.t("Rien de prévu")
            tailleGrand: moi.width >= 330 ? 38 : 30
        }
        Text { visible: text !== "" && feuille.height > 118; width: parent.width; elide: Text.ElideRight; text: moi.quand; color: Theme.retro ? Theme.etiquette : Theme.accentTexte; font.family: Theme.police; font.pixelSize: 12 }
    }
    Item {
        visible: moi.large && moi.pied
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 24
        Rectangle { width: parent.width; height: 1; color: Theme.bordModule }
        Text { anchors { left: parent.left; bottom: parent.bottom }
            text: Langue.t("Demain"); color: Theme.encreModule; font.family: Theme.policeDonnees; font.pixelSize: 12 }
        Text { anchors { right: parent.right; bottom: parent.bottom }
            text: moi.demain === 0 ? Langue.t("rien de prévu") : moi.demain + " " + Langue.t("rendez-vous"); color: Theme.paleModule; font.family: Theme.policeDonnees; font.pixelSize: 12 }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Bureau.ouvrirVue("calendrier")
    }
}
