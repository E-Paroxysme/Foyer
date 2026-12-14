// Géré par Foyer. Signale qu'une liste continue plus bas : un fondu vers la
// couleur du fond et une petite flèche, au bas de la zone qui défile, tant qu'il
// reste quelque chose à voir. Sans ça, une ligne coupée par le bord ne dit pas
// qu'il y a une suite.
//   IndiceSuite { vue: liste; anchors.left: liste.left; anchors.right: liste.right; anchors.bottom: liste.bottom }
import QtQuick

Item {
    id: indice
    required property Flickable vue
    property color fond: Theme.panneau
    height: 40
    readonly property bool suite: vue.contentHeight > vue.height + 2 && vue.contentY + vue.height < vue.contentHeight - 2
    opacity: suite ? 1 : 0
    visible: opacity > 0
    Behavior on opacity {
        NumberAnimation { duration: Theme.duree * 0.4 }
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(indice.fond.r, indice.fond.g, indice.fond.b, 0) }
            GradientStop { position: 0.75; color: Qt.rgba(indice.fond.r, indice.fond.g, indice.fond.b, 0.92) }
        }
    }
    // Clic : descendre d'une page
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        text: "⌄"
        color: Theme.paleModule
        font.pixelSize: 20
        MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            cursorShape: Qt.PointingHandCursor
            onClicked: indice.vue.contentY = Math.min(indice.vue.contentHeight - indice.vue.height, indice.vue.contentY + indice.vue.height * 0.8)
        }
    }
}
