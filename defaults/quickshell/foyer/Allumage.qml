// Géré par Foyer. Fin de l'écran de démarrage, effet « vieux téléviseur » :
// le logo disquette (identique à la dernière image de Plymouth) se replie en
// une barre lumineuse, puis l'écran s'ouvre depuis cette barre et laisse voir
// ce qu'il y a derrière (écran de connexion ou bureau). Un peu plus d'une
// seconde ; un clic ou une touche le passe.
// Utilisé par le greeter (shell.qml de /usr/share/foyer/greeter) et par la
// session (Demarrage.qml), sans dépendre du thème.
import QtQuick

Item {
    id: allumage
    property color fond: "#d9d6cf"
    property color accent: "#ff5a1f"
    property bool joue: false
    signal termine

    function jouer() {
        joue = true;
        visible = true;
        sequence.restart();
    }
    function finir() {
        sequence.stop();
        joue = false;
        visible = false;
        termine();
    }

    visible: false

    // Noir du tube, visible quand l'image se replie
    Rectangle {
        id: noir
        anchors.fill: parent
        color: "#141412"
        opacity: 0
    }

    // L'image de fin de Plymouth
    Rectangle {
        id: image
        anchors.fill: parent
        color: allumage.fond
        transform: Scale {
            id: replie
            origin.x: image.width / 2
            origin.y: image.height / 2
        }
        Image {
            // Mêmes positions que foyer.script : corps à cy - 90
            x: Math.round(parent.width / 2) - 132
            y: Math.round(parent.height / 2) - 90
            source: Qt.resolvedUrl("logo-demarrage.png")
            smooth: false
        }
    }

    // Les deux moitiés qui s'écartent depuis la barre
    Rectangle {
        id: haut
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: parent.height / 2
        color: "#141412"
        visible: false
    }
    Rectangle {
        id: bas
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: parent.height / 2
        color: "#141412"
        visible: false
    }
    // Barre lumineuse
    Rectangle {
        id: barre
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height / 2 - height / 2
        width: parent.width * 0.92
        height: 4
        radius: 2
        color: "white"
        opacity: 0
        Rectangle {
            anchors.centerIn: parent
            width: parent.width
            height: 28
            radius: 14
            color: allumage.accent
            opacity: 0.35
            z: -1
        }
    }
    // Éclair blanc à l'ouverture
    Rectangle {
        id: eclair
        anchors.fill: parent
        color: "white"
        opacity: 0
    }

    MouseArea {
        anchors.fill: parent
        onClicked: allumage.finir()
    }
    Keys.onPressed: allumage.finir()

    SequentialAnimation {
        id: sequence
        ScriptAction {
            script: {
                replie.xScale = 1;
                replie.yScale = 1;
                image.visible = true;
                noir.opacity = 0;
                haut.visible = false;
                bas.visible = false;
                haut.height = allumage.height / 2;
                bas.height = allumage.height / 2;
                barre.opacity = 0;
                barre.width = allumage.width * 0.92;
                eclair.opacity = 0;
            }
        }
        PauseAnimation { duration: 350 }
        // 1. L'image se replie en une barre
        PropertyAction { target: noir; property: "opacity"; value: 1 }
        ParallelAnimation {
            NumberAnimation { target: replie; property: "yScale"; to: 0.008; duration: 200; easing.type: Easing.InCubic }
            NumberAnimation { target: replie; property: "xScale"; to: 0.94; duration: 200; easing.type: Easing.InQuad }
            SequentialAnimation {
                PauseAnimation { duration: 130 }
                NumberAnimation { target: barre; property: "opacity"; to: 1; duration: 70 }
            }
        }
        PropertyAction { target: image; property: "visible"; value: false }
        // 2. La barre seule, un instant
        NumberAnimation { target: barre; property: "width"; to: allumage.width; duration: 160; easing.type: Easing.OutQuad }
        PauseAnimation { duration: 80 }
        // 3. L'écran s'ouvre depuis la barre
        ScriptAction {
            script: {
                noir.opacity = 0;
                haut.visible = true;
                bas.visible = true;
                eclair.opacity = 0.85;
            }
        }
        ParallelAnimation {
            NumberAnimation { target: haut; property: "height"; to: 0; duration: 380; easing.type: Easing.OutCubic }
            NumberAnimation { target: bas; property: "height"; to: 0; duration: 380; easing.type: Easing.OutCubic }
            NumberAnimation { target: barre; property: "opacity"; to: 0; duration: 220 }
            NumberAnimation { target: eclair; property: "opacity"; to: 0; duration: 450; easing.type: Easing.OutQuad }
        }
        ScriptAction { script: allumage.finir() }
    }
}
