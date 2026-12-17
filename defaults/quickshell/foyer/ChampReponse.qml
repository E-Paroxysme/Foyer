// Géré par Foyer. Réponse directe à une notification (messageries) : un champ,
// Entrée envoie. La notification doit l'accepter (n.hasInlineReply) et le
// serveur l'annoncer (inlineReplySupported, Pastille.qml).
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: champ
    required property var notification
    signal envoye
    function prendreFocus() { saisie.forceActiveFocus(); }
    Layout.fillWidth: true
    implicitHeight: 34
    radius: 10
    color: Theme.voile(0.06)
    border.width: 1
    border.color: saisie.activeFocus ? Theme.accent : Theme.trait

    TextInput {
        id: saisie
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 40
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.texte
        font.family: Theme.police
        font.pixelSize: 13
        clip: true
        selectByMouse: true
        onAccepted: champ.envoyer()
        Keys.onEscapePressed: { text = ""; focus = false; }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: saisie.text === ""
            text: (champ.notification && champ.notification.inlineReplyPlaceholder) || Langue.t("Répondre…")
            color: Theme.discret
            font: saisie.font
        }
    }
    function envoyer() {
        const t = saisie.text.trim();
        if (t === "" || !notification)
            return;
        notification.sendInlineReply(t);
        saisie.text = "";
        envoye();
    }
    // Envoyer (flèche)
    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 28
        height: 26
        radius: 8
        color: saisie.text.trim() !== "" ? Theme.accent : "transparent"
        Text {
            anchors.centerIn: parent
            text: "↵"
            color: saisie.text.trim() !== "" ? Theme.surAccent : Theme.discret
            font.pixelSize: 14
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: champ.envoyer()
        }
    }
}
