// Géré par Foyer. Touche d'appareil (thème Atelier) : relief, petite LED,
// enfoncement au clic. Sert aux tuiles, aux commandes du lecteur, aux réglages.
//   Touche { texte: "MUET"; led: true; allumee: muet; onClic: ... }
import QtQuick

Item {
    id: touche
    property string texte: ""              // inscription (mono, capitales)
    property string trace: ""              // icône au trait (tracé SVG 24×24)
    property string glyphe: ""             // ou un caractère (▶, ■…)
    property url image: ""                 // ou une image (icône d'application)
    property string initiale: ""           // lettre affichée si l'image manque
    property bool led: false               // afficher la LED en haut à gauche
    property bool allumee: false           // LED allumée
    property bool sombre: false            // touche noire (actions)
    property bool accent: false            // touche orange (action principale)
    property bool enfoncee: false          // reste enfoncée (interrupteur)
    property bool actif: true
    property bool choisie: false           // sélection au clavier
    property real arrondi: 12
    property int tailleTexte: 11
    property real tailleIcone: 22
    // Ajustement automatique quand l'inscription ne tient pas : lettres moins
    // espacées, puis texte plus petit (l'icône reste), et en dernier recours
    // icône masquée. Ainsi une touche d'une rangée ne perd pas son icône alors
    // que ses voisines la gardent.
    TextMetrics {
        id: mesure
        font.family: Theme.policeMono
        font.pixelSize: touche.tailleTexte
        font.weight: Font.DemiBold
        text: touche.texte
    }
    readonly property real placeTexte: width - 16 - (trace !== "" ? tailleIcone + 7 : 0)
    readonly property real reduction: Math.max(9, tailleTexte - 2) / tailleTexte
    // 0 normal · 1 lettres serrées · 2 texte réduit · 3 sans icône · 4 sans icône, texte réduit
    readonly property int serrage: texte === "" || width <= 0 ? 0
        : (mesure.advanceWidth + 1.2 * texte.length <= placeTexte ? 0
        : (mesure.advanceWidth + 0.2 * texte.length <= placeTexte ? 1
        : (mesure.advanceWidth * reduction + 0.2 * texte.length <= placeTexte ? 2
        : (mesure.advanceWidth + 0.2 * texte.length <= width - 16 ? 3 : 4))))
    readonly property bool appuyee: (zone.pressed && actif) || enfoncee
    readonly property color encre: accent ? Theme.surAccent : (sombre ? Theme.surSombre : Theme.encre)
    signal clic
    signal clicDroit

    implicitWidth: Math.max(44, contenu.implicitWidth + 24)
    implicitHeight: 40
    opacity: actif ? 1 : 0.4

    // Ombre portée sous la touche : disparaît quand elle s'enfonce.
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 2
        radius: touche.arrondi
        color: touche.sombre ? Theme.toucheSombreOmbre : (touche.accent ? Theme.accentFonce : Theme.toucheOmbre)
        opacity: touche.appuyee ? 0 : 1
    }
    Rectangle {
        id: face
        width: parent.width
        height: parent.height - 2
        y: touche.appuyee ? 2 : 0
        radius: touche.arrondi
        border.width: touche.choisie ? 2 : 1
        border.color: touche.choisie ? Theme.accent : (touche.sombre ? Theme.toucheSombreBord : (touche.accent ? Theme.accentFonce : Theme.toucheBord))
        gradient: Gradient {
            GradientStop { position: 0; color: touche.accent ? Qt.lighter(Theme.accent, 1.08) : (touche.sombre ? Theme.toucheSombreHaut : Theme.toucheHaut) }
            GradientStop { position: 1; color: touche.accent ? Theme.accent : (touche.sombre ? Theme.toucheSombreBas : Theme.toucheBas) }
        }
        Behavior on y {
            NumberAnimation { duration: 60 }
        }

        Rectangle {
            visible: touche.led
            x: 8
            y: 8
            width: 6
            height: 6
            radius: 3
            color: touche.allumee ? Theme.accent : (touche.sombre ? Theme.ledEteinteSombre : Theme.ledEteinte)
            Rectangle {
                visible: touche.allumee
                anchors.centerIn: parent
                width: 14
                height: 14
                radius: 7
                color: Theme.accent
                opacity: 0.25
            }
        }

        Row {
            id: contenu
            anchors.centerIn: parent
            spacing: 7
            Icone {
                visible: touche.trace !== "" && touche.serrage < 3
                anchors.verticalCenter: parent.verticalCenter
                trace: touche.trace
                taille: touche.tailleIcone
                couleur: touche.encre
            }
            Text {
                // Pas d'icône trouvée, ou image illisible : l'initiale de l'appli
                visible: touche.initiale !== "" && touche.glyphe === "" && touche.trace === "" && (touche.image == "" || imageTouche.status !== Image.Ready)
                anchors.verticalCenter: parent.verticalCenter
                text: touche.initiale
                color: Theme.accentTexte
                font.family: Theme.policeMono
                font.pixelSize: touche.tailleIcone * 0.8
                font.weight: Font.DemiBold
            }
            Image {
                id: imageTouche
                visible: touche.image != "" && status === Image.Ready
                anchors.verticalCenter: parent.verticalCenter
                source: touche.image
                width: touche.tailleIcone
                height: touche.tailleIcone
                sourceSize.width: touche.tailleIcone * 2
                sourceSize.height: touche.tailleIcone * 2
                asynchronous: true
            }
            Text {
                visible: touche.glyphe !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: touche.glyphe
                color: touche.encre
                font.pixelSize: touche.tailleIcone * 0.72
            }
            Text {
                visible: touche.texte !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: touche.texte
                color: touche.encre
                font.family: Theme.policeMono
                font.pixelSize: touche.serrage === 2 || touche.serrage === 4 ? Math.max(9, touche.tailleTexte - 2) : touche.tailleTexte
                font.weight: Font.DemiBold
                font.letterSpacing: touche.serrage === 0 ? 1.2 : 0.2
            }
        }
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: touche.actif ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => {
            if (!touche.actif)
                return;
            if (mouse.button === Qt.RightButton)
                touche.clicDroit();
            else {
                Sons.jouer("touche");
                touche.clic();
            }
        }
    }
}
