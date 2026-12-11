// Géré par Foyer. La date de l'en-tête du hub : un clic ouvre le calendrier.
import QtQuick

Text {
    id: racine
    property date date: new Date()
    property bool majuscules: false
    signal clic

    // Date complète si elle tient, sinon abrégée (« ven. 11 déc. ») : à côté de
    // la batterie dans une en-tête étroite, elle ne passe plus dessous.
    readonly property string libelleLong: date.toLocaleDateString(Qt.locale(Langue.locale), "dddd d MMMM")
    readonly property string libelleCourt: date.toLocaleDateString(Qt.locale(Langue.locale), "ddd d MMM")
    readonly property string libelle: width > 0 && mesureLong.advanceWidth > width ? libelleCourt : libelleLong
    text: majuscules ? libelle.toUpperCase() : libelle
    elide: Text.ElideRight
    TextMetrics {
        id: mesureLong
        font: racine.font
        text: racine.majuscules ? racine.libelleLong.toUpperCase() : racine.libelleLong
    }
    color: zone.containsMouse ? Theme.accentClair : Theme.discret
    font.family: Theme.police
    font.pixelSize: majuscules ? 12 : 14
    font.weight: Font.Medium
    font.letterSpacing: majuscules ? 2 : 0

    MouseArea {
        id: zone
        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: racine.clic()
    }
}
