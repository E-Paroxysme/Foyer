// Géré par Foyer. Bibelot « Piles » : batterie du PC, du téléphone (KDE Connect,
// bin/foyer-telephone batterie), de la souris, du casque… (UPower, quand
// l'appareil donne son niveau). Petit : la plus urgente seulement.
import QtQuick
import Quickshell
import Quickshell.Services.UPower

SocleBibelot {
    id: moi
    property var telephones: []
    readonly property var pc: UPower.displayDevice
    readonly property var piles: {
        const res = [];
        if (pc && pc.isLaptopBattery) {
            const s = UPower.onBattery ? pc.timeToEmpty : pc.timeToFull;
            const duree = s > 60 ? Math.floor(s / 3600) + " h " + String(Math.floor(s % 3600 / 60)).padStart(2, "0") : "";
            res.push({ nom: Langue.t("PC"), valeur: pc.percentage, enCharge: !UPower.onBattery, note: UPower.onBattery ? duree : (duree || Langue.t("secteur")) });
        }
        for (const t of telephones)
            res.push({ nom: telephones.length > 1 ? t.nom : (t.genre === "tablet" ? Langue.t("Tablette") : Langue.t("Téléphone")), valeur: t.charge / 100, enCharge: t.enCharge, note: "" });
        // Types d'appareil d'UPower
        const noms = { 5: Langue.t("Souris"), 6: Langue.t("Clavier"), 12: Langue.t("Manette"), 13: Langue.t("Stylet"), 17: Langue.t("Casque"), 19: Langue.t("Casque") };
        for (const d of (UPower.devices ? UPower.devices.values : []))
            if (d && !d.isLaptopBattery && d.type > 4 && d.percentage > 0 && !(d.type === 8 && telephones.length))
                res.push({ nom: noms[d.type] || d.model || Langue.t("Appareil"), valeur: d.percentage, enCharge: d.state === 1, note: "" });
        return res;
    }
    readonly property bool petit: width < 235 || height < 175
    readonly property var urgente: piles.length ? piles.reduce((a, b) => b.valeur < 0.2 && b.valeur < a.valeur ? b : a) : null
    titre: petit && urgente ? urgente.nom : Langue.t("Piles")
    detail: petit && urgente ? Math.round(urgente.valeur * 100) + " %" : ""
    alerte: petit && !!urgente && basse(urgente)
    allume: piles.some(p => basse(p) || p.enCharge)
    function basse(p) { return p.valeur <= 0.2 && !p.enCharge; }

    Commande {
        nom: "téléphone"
        commande: [Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-telephone", "batterie"]
        intervalle: 120000
        auDemarrage: true
        silencieux: true
        onResultat: d => moi.telephones = Array.from(d)
    }

    Text {
        visible: moi.piles.length === 0
        anchors.fill: parent
        text: Langue.t("Aucune batterie détectée")
        wrapMode: Text.WordWrap
        color: Theme.paleModule
        font.family: Theme.police
        font.pixelSize: 12
    }
    Pile {
        visible: moi.petit && !!moi.urgente
        width: parent.width
        height: Theme.retro ? Math.min(46, parent.height) : 7
        anchors.verticalCenter: parent.verticalCenter
        valeur: moi.urgente ? moi.urgente.valeur : 0
        enCharge: !!moi.urgente && moi.urgente.enCharge
    }
    // Le compartiment
    Rectangle {
        id: bac
        visible: !moi.petit && moi.piles.length > 0
        anchors.fill: parent
        radius: 12
        color: Theme.retro ? Theme.creux : "transparent"
        border.width: Theme.retro ? 1 : 0
        border.color: Theme.toucheBord
        readonly property int nombre: Math.min(moi.piles.length, Math.max(1, Math.floor((height - 12) / 50)))
        readonly property real pas: Math.min(72, (height - (Theme.retro ? 14 : 0)) / Math.max(1, nombre))
        Repeater {
            model: moi.piles.slice(0, bac.nombre)
            delegate: Item {
                id: rang
                required property var modelData
                required property int index
                x: Theme.retro ? 14 : 2
                y: (Theme.retro ? 6 : 0) + index * bac.pas
                width: bac.width - 2 * x
                height: bac.pas
                Text { id: nomPile; y: 4; text: Theme.retro ? rang.modelData.nom.toUpperCase() : rang.modelData.nom; color: Theme.encreModule; font.family: Theme.police; font.pixelSize: Theme.retro ? 11 : 13; font.weight: Theme.retro ? Font.DemiBold : Font.Normal; font.letterSpacing: Theme.retro ? 1 : 0; elide: Text.ElideRight; width: parent.width - droite.width - 8 }
                Row {
                    id: droite
                    anchors { right: parent.right; verticalCenter: nomPile.verticalCenter }
                    spacing: 8
                    Text { visible: text !== ""; anchors.verticalCenter: parent.verticalCenter; text: moi.basse(rang.modelData) ? Langue.t("à charger") : rang.modelData.note; color: moi.basse(rang.modelData) ? Theme.alerte : Theme.paleModule; font.family: Theme.police; font.pixelSize: 11 }
                    Text { text: (rang.modelData.enCharge ? "⚡ " : "") + Math.round(rang.modelData.valeur * 100) + " %"; color: Theme.encreModule; font.family: Theme.police; font.pixelSize: Theme.retro ? 11 : 13; font.weight: Font.DemiBold }
                }
                Pile {
                    anchors { left: parent.left; right: parent.right; top: nomPile.bottom; topMargin: Theme.retro ? 4 : 8 }
                    height: Theme.retro ? Math.max(16, Math.min(36, bac.pas - 28)) : 6
                    valeur: rang.modelData.valeur
                    enCharge: rang.modelData.enCharge
                }
            }
        }
    }
}
