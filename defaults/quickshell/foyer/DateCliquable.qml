// Géré par Foyer. La date de l'en-tête du hub : un clic ouvre le calendrier.
// Date complète si elle tient, sinon abrégée (« ven. 11 déc. ») : à côté de
// la batterie dans une en-tête étroite, elle ne passe plus dessous.
// La largeur souhaitée est celle de la date complète, quel que soit le texte
// affiché : le choix court/long ne fait pas varier la largeur (pas de boucle).
import QtQuick

Item {
    id: racine
    property date date: new Date()
    property bool majuscules: false
    signal clic

    readonly property string libelleLong: date.toLocaleDateString(Qt.locale(Langue.locale), "dddd d MMMM")
    readonly property string libelleCourt: date.toLocaleDateString(Qt.locale(Langue.locale), "ddd d MMM")
    readonly property bool court: width > 0 && mesureLong.advanceWidth > width + 0.5
    implicitWidth: mesureLong.advanceWidth
    implicitHeight: texte.implicitHeight

    TextMetrics {
        id: mesureLong
        font: texte.font
        text: racine.majuscules ? racine.libelleLong.toUpperCase() : racine.libelleLong
    }
    Text {
        id: texte
        anchors.fill: parent
        verticalAlignment: Text.AlignVCenter
        readonly property string libelle: racine.court ? racine.libelleCourt : racine.libelleLong
        text: racine.majuscules ? libelle.toUpperCase() : libelle
        elide: Text.ElideRight
        color: zone.containsMouse ? Theme.accentClair : Theme.discret
        font.family: Theme.police
        font.pixelSize: racine.majuscules ? 12 : 14
        font.weight: Font.Medium
        font.letterSpacing: racine.majuscules ? 2 : 0
    }
    MouseArea {
        id: zone
        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: racine.clic()
    }
}
