// Géré par Foyer. Un bibelot à sa taille : dessiné pour des cases de 50 px, puis
// mis à l'échelle de la grille de l'écran. Sert sur le bureau et dans « Ranger le
// bureau ». Une erreur dans un bibelot perso reste dans son cadre.
import QtQuick
import "Bibelots.js" as B

Item {
    id: vue
    required property string cle
    property int l: 4                       // en cases
    property int h: 3
    property real pas: Bureau.grille.pas
    readonly property real k: pas / B.REFERENCE
    readonly property var def: Bureau.definitions[cle] || null
    signal clicDroit

    width: l * pas - B.ECART * k
    height: h * pas - B.ECART * k

    // Sous le contenu : reçoit le clic droit que personne n'a pris
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: vue.clicDroit()
    }
    Item {
        width: vue.width / vue.k
        height: vue.height / vue.k
        scale: vue.k
        transformOrigin: Item.TopLeft
        Component { id: cPiles; BibelotPiles {} }
        Component { id: cEphemeride; BibelotEphemeride {} }
        Component { id: cCarnet; BibelotCarnet {} }
        Component { id: cChapitres; BibelotChapitres {} }
        Component { id: cHorloge; BibelotHorloge {} }
        Component { id: cSimple; BibelotSimple { fiche: vue.def.perso } }
        Loader {
            anchors.fill: parent
            active: !!vue.def && !(vue.def.perso && vue.def.perso.source)
            sourceComponent: ({ piles: cPiles, ephemeride: cEphemeride, carnet: cCarnet, chapitres: cChapitres, horloge: cHorloge })[vue.cle] || cSimple
        }
        // Bibelot perso dessiné en QML
        Loader {
            id: libre
            anchors.fill: parent
            active: !!(vue.def && vue.def.perso && vue.def.perso.source)
            source: active ? Bureau.adresse(vue.def.perso.source) : ""
        }
        SocleBibelot {
            visible: libre.status === Loader.Error
            anchors.fill: parent
            titre: vue.def ? vue.def.nom : ""
            Text { anchors.fill: parent; wrapMode: Text.Wrap; text: Langue.t("Erreur dans Bibelot.qml : voir « qs -c foyer log »."); color: Theme.alerte; font.family: Theme.police; font.pixelSize: 12 }
        }
    }
}
