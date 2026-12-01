// Géré par Foyer. En-tête des vues du hub (thème Atelier) : touche retour,
// titre en capitales, information à droite.
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: entete
    property string titre: ""
    property string detail: ""
    property color couleurDetail: Theme.etiquette
    property color couleurTitre: Theme.encre
    signal retour
    spacing: 14

    Touche {
        implicitHeight: 36
        arrondi: 9
        texte: Langue.t("◀ RETOUR")
        tailleTexte: 10
        onClic: entete.retour()
    }
    Text {
        text: entete.titre
        color: entete.couleurTitre
        font.family: Theme.policeMono
        font.pixelSize: 16
        font.weight: Font.DemiBold
        font.letterSpacing: 3
    }
    Item { Layout.fillWidth: true }
    Text {
        text: entete.detail
        color: entete.couleurDetail
        font.family: Theme.policeMono
        font.pixelSize: 11
        font.letterSpacing: 1.5
    }
}
