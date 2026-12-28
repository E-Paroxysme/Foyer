// Géré par Foyer. Bibelot « Chapitres » : le plus récent en grand, les autres
// sur un ticket qui défile à la molette (ou en liste). Clic : le chapitre s'ouvre
// et passe en lu. Clic droit : le tableau des séries.
import QtQuick

SocleBibelot {
    id: moi
    readonly property var donnees: Bureau.chapitres
    readonly property var liste: donnees.triees
    readonly property var premier: liste.length ? liste[0] : null
    readonly property var reste: Theme.retro ? liste.slice(1) : liste
    readonly property bool vide: donnees.reglages.series.length === 0
    readonly property bool neuf: !!premier && !premier.lu && !premier.ancien
    readonly property bool avecTicket: height >= 215 && reste.length > 0
    function court(c) { return Theme.retro ? String(c).replace("Chapitre ", "ch. ") : c; }

    titre: Langue.t("Chapitres") + (width >= 300 && !vide ? "  ·  " + (donnees.enCours ? Langue.t("Vérification…") : donnees.verifie ? donnees.heure : "") : "")
    detail: donnees.nouveaux > 0 ? String(donnees.nouveaux) : ""
    allume: donnees.nouveaux > 0

    Afficheur {
        id: afficheur
        visible: Theme.retro || moi.liste.length === 0 || !moi.avecTicket
        width: parent.width
        height: Math.min(parent.height, 60)
        tailleGrand: Theme.retro ? 26 : 17
        cliquable: true
        grand: moi.vide ? Langue.t("Choisir mes séries")
             : moi.premier ? (moi.neuf && Theme.retro ? Langue.t("NOUVEAU ▸ ") : "") + moi.premier.serie : Langue.t("Rien de neuf")
        petit: moi.premier && !moi.vide ? (Theme.retro ? String(moi.premier.chapitre).replace("Chapitre ", "ch.") : moi.premier.chapitre) : ""
        onClic: moi.premier && !moi.vide ? moi.donnees.lire(moi.premier.id) : Bureau.panneauChapitres = true
    }
    // Fente et ticket (Atelier) ; simple liste ailleurs
    Rectangle { visible: Theme.retro && moi.avecTicket; x: 6; y: 70; width: parent.width - 12; height: 6; radius: 3; color: Theme.toucheSombre }
    Rectangle {
        id: ticket
        visible: moi.avecTicket
        x: Theme.retro ? 14 : 0
        y: Theme.retro ? 73 : 0
        width: parent.width - 2 * x
        height: Math.min(parent.height - y - (Theme.retro ? 4 : 0), rouleau.contentHeight + (Theme.retro ? 22 : 0))
        color: Theme.retro ? Theme.toucheHaut : "transparent"
        border.width: Theme.retro ? 1 : 0
        border.color: Theme.creux
        ListView {
            id: rouleau
            anchors.fill: parent
            anchors.margins: Theme.retro ? 11 : 0
            clip: true
            spacing: Theme.retro ? 0 : 5
            model: moi.avecTicket ? moi.reste : []
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                id: billet
                required property var modelData
                required property int index
                readonly property bool neuf: !modelData.lu && !modelData.ancien
                width: rouleau.width
                height: Theme.retro ? 45 : 48
                radius: Theme.retro ? 0 : Theme.arrondiLigne
                color: Theme.retro ? "transparent" : Theme.voile(zone.containsMouse ? 0.12 : (neuf ? 0.08 : 0.03))
                Rectangle { id: point; x: Theme.retro ? 0 : 11; y: Theme.retro ? 8 : 12; width: 7; height: 7; radius: 4; color: billet.neuf ? Theme.accent : "transparent"; border.width: billet.neuf ? 0 : 1; border.color: Theme.retro ? Theme.ledEteinte : Theme.paleModule }
                Column {
                    x: point.x + 16
                    y: Theme.retro ? 3 : 6
                    width: parent.width - x - 6
                    spacing: 2
                    Text { width: parent.width; elide: Text.ElideRight; text: Theme.retro ? String(billet.modelData.serie).toUpperCase() : billet.modelData.serie; color: zone.containsMouse ? Theme.accentTexte : Theme.encreModule; opacity: billet.modelData.lu ? 0.6 : 1; font.family: Theme.policeDonnees; font.pixelSize: Theme.retro ? 11 : 13; font.weight: billet.neuf ? Font.DemiBold : Font.Medium }
                    Text { width: parent.width; elide: Text.ElideRight; text: moi.court(billet.modelData.chapitre); color: Theme.paleModule; font.family: Theme.policeDonnees; font.pixelSize: 11 }
                }
                Row {
                    visible: Theme.retro && billet.index < moi.reste.length - 1
                    anchors { bottom: parent.bottom; bottomMargin: 3 }
                    spacing: 4
                    Repeater { model: Math.floor(rouleau.width / 8); delegate: Rectangle { width: 4; height: 1; color: Theme.moduleBord } }
                }
                MouseArea { id: zone; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: moi.donnees.lire(billet.modelData.id) }
            }
        }
    }
    // Bord déchiré
    Row {
        visible: Theme.retro && ticket.visible
        x: ticket.x
        y: ticket.y + ticket.height - 3
        clip: true
        width: ticket.width
        height: 7
        Repeater { model: Math.ceil(ticket.width / 9); delegate: Item { width: 9; height: 7; Rectangle { x: 1; y: -4; width: 7; height: 7; rotation: 45; color: Theme.toucheHaut } } }
    }
}
