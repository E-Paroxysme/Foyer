// Géré par Foyer. Petit bouton aux couleurs du thème.
// rond : entièrement arrondi ; plein : fond accent (bouton principal).
import QtQuick

Rectangle {
    id: bouton
    property string glyphe
    property string icone                 // icône au trait (Icone.qml, ex. « fermer ») plutôt qu'un caractère
    property string texte                 // bouton avec un mot (« Ajouter ») plutôt qu'un symbole
    property bool actif: true
    property bool rond: false
    property bool plein: false
    property color survol: Theme.carteChoisie
    signal clic

    implicitWidth: texte ? libelle.implicitWidth + 28 : (plein ? 44 : 36)
    implicitHeight: texte ? 32 : (plein ? 44 : 36)
    // Thème Atelier : les boutons à texte deviennent des touches en relief.
    property bool touche: false           // un symbole en relief aussi (retour)
    readonly property bool enRelief: Theme.retro && (texte !== "" || plein || touche)
    border.width: enRelief ? 1 : (texte && !plein ? 1 : 0)
    border.color: enRelief ? (plein ? Theme.accentFonce : Theme.toucheBord) : Theme.trait
    radius: (rond && !enRelief) || (plein && !(Theme.retro && texte)) ? height / 2 : (Theme.retro ? 9 : 10)
    opacity: actif ? 1 : 0.35
    color: plein ? Theme.accent : (enRelief ? Theme.toucheBas : (zone.containsMouse && actif ? survol : "transparent"))
    gradient: enRelief && !plein ? degradeRelief : null
    Gradient {
        id: degradeRelief
        GradientStop { position: 0; color: Theme.toucheHaut }
        GradientStop { position: 1; color: Theme.toucheBas }
    }
    Rectangle {
        visible: bouton.enRelief && !zone.pressed
        z: -1
        anchors.fill: parent
        anchors.topMargin: 2
        anchors.bottomMargin: -2
        radius: parent.radius
        color: bouton.plein ? Theme.accentFonce : Theme.toucheOmbre
    }
    transform: Translate { y: bouton.enRelief && zone.pressed ? 2 : 0 }
    scale: !bouton.enRelief && zone.pressed ? 0.94 : 1
    Behavior on scale {
        NumberAnimation { duration: 90 }
    }

    Icone {
        visible: bouton.icone !== "" && bouton.texte === ""
        anchors.centerIn: parent
        nom: bouton.icone
        taille: 18
        couleur: bouton.plein ? Theme.surAccent : (zone.containsMouse && bouton.actif ? Theme.accentTexte : Theme.texte)
    }
    Text {
        id: libelle
        visible: bouton.icone === "" || bouton.texte !== ""
        anchors.centerIn: parent
        text: bouton.texte || bouton.glyphe
        font.family: Theme.retro && bouton.texte ? Theme.policeMono : Theme.police
        font.weight: bouton.texte ? Font.DemiBold : Font.Normal
        color: bouton.plein ? Theme.surAccent : (zone.containsMouse && bouton.actif ? Theme.accentTexte : Theme.texte)
        font.pixelSize: bouton.texte ? 13 : 16
    }
    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        onClicked: if (bouton.actif) bouton.clic()
    }
}
