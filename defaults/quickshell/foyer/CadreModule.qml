// Géré par Foyer. Cadre commun des petits modules du hub (météo, calendrier,
// radio, disque, notes, mixeur) : fond de module, titre en petites capitales,
// information à droite. Clic sur le titre : ouvre la vue complète si « ouvrir ».
import QtQuick
import QtQuick.Layouts

Item {
    id: cadre
    property string titre: ""
    property string detail: ""
    property real marge: 14
    property bool cliquable: false
    // Hauteur de la case dans sa ligne (modules côte à côte) : le fond s'étire
    // jusque-là, sans changer la hauteur mesurée du module.
    property real hauteurFond: 0
    property color teinte: Theme.retro ? Theme.module : Theme.carte
    signal ouvrir
    default property alias contenu: colonne.data
    readonly property color encre: Theme.retro ? Theme.encre : Theme.texte
    readonly property color pale: Theme.retro ? Theme.etiquette : Theme.discret

    Layout.fillWidth: true
    implicitHeight: colonne.implicitHeight + (titre ? tete.height + 8 : 0) + 2 * marge
    Rectangle {
        id: fond
        width: parent.width
        height: Math.max(parent.height, cadre.hauteurFond)
        radius: Theme.retro ? 16 : Theme.arrondiCarte
        color: cadre.teinte
        border.width: 1
        border.color: Theme.retro ? Theme.moduleBord : (zoneTitre.containsMouse ? Theme.accent : Theme.trait)
    }

    // Clic n'importe où (hors commandes) : la vue complète
    MouseArea {
        anchors.fill: fond
        enabled: cadre.cliquable
        cursorShape: cadre.cliquable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: cadre.ouvrir()
    }

    RowLayout {
        id: tete
        visible: cadre.titre !== ""
        x: cadre.marge
        y: cadre.marge - 2
        width: parent.width - 2 * cadre.marge
        height: 14
        Text {
            text: Theme.retro ? cadre.titre : cadre.titre.charAt(0) + cadre.titre.slice(1).toLowerCase()
            color: zoneTitre.containsMouse ? Theme.accentTexte : cadre.pale
            font.family: Theme.policeEtiquette
            font.pixelSize: Theme.retro ? 10 : 12
            font.weight: Theme.retro ? Font.Normal : Font.DemiBold
            font.letterSpacing: Theme.retro ? 2 : 0.2
        }
        Item { Layout.fillWidth: true }
        Text {
            text: cadre.detail
            color: cadre.pale
            font.family: Theme.policeEtiquette
            font.pixelSize: Theme.retro ? 10 : 11
            font.letterSpacing: Theme.retro ? 1.5 : 0
            elide: Text.ElideRight
            Layout.maximumWidth: cadre.width * 0.55
        }
    }
    MouseArea {
        id: zoneTitre
        visible: cadre.cliquable && cadre.titre !== ""
        x: tete.x
        y: tete.y - 4
        width: tete.width
        height: tete.height + 8
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: cadre.ouvrir()
    }

    ColumnLayout {
        id: colonne
        x: cadre.marge
        y: cadre.marge + (cadre.titre ? tete.height + 8 : 0)
        width: parent.width - 2 * cadre.marge
        spacing: 8
    }
}
