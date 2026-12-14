// Géré par Foyer. Repères du glisser-déposer des modules : trait de dépôt, ligne pleine, ligne trop large, module tenu.
import QtQuick
import QtQuick.Layouts
import "Disposition.js" as Disposition

Item {
    id: reperes
    required property var hub
    // Glisser-déposer : où le module va tomber
    Rectangle {
        id: repere
        readonly property var c: hub.cibleGlisse
        visible: hub.glisse !== "" && !!c && c.ok && c.zone !== "tiroir" && c.h > 0
        x: c && c.w > 0 ? c.x : 0
        y: c ? c.y : 0
        width: c && c.w > 0 ? c.w : reperes.width
        height: c ? c.h : 4
        radius: 2
        color: Theme.accent
        z: 40
        Behavior on x { NumberAnimation { duration: 90 } }
        Behavior on y { NumberAnimation { duration: 90 } }
    }
    // Ligne déjà pleine : 3 modules au plus
    Rectangle {
        readonly property var c: hub.cibleGlisse
        visible: hub.glisse !== "" && !!c && !!c.plein
        x: c && c.plein ? c.x : 0
        y: c && c.plein ? c.y : 0
        width: c && c.plein ? c.w : 0
        height: c && c.plein ? c.h : 0
        radius: Theme.arrondiModule
        color: Qt.rgba(0.1, 0.1, 0.1, 0.35)
        z: 40
        Rectangle {
            anchors.centerIn: parent
            width: pleinTxt.implicitWidth + 16
            height: 22
            radius: 6
            color: Theme.toucheSombre
            Text {
                id: pleinTxt
                anchors.centerIn: parent
                text: Langue.t("3 MODULES AU PLUS SUR UNE LIGNE")
                color: Theme.surSombre
                font.family: Theme.policeMono
                font.pixelSize: 10
                font.letterSpacing: 1
            }
        }
    }
    // Ligne trop large : un module passe à la ligne
    Repeater {
        model: hub.edition ? hub.geo.rangees.filter(r => r.coupee) : []
        delegate: Rectangle {
            required property var modelData
            x: modelData.x + modelData.w - width - 10
            y: modelData.y + modelData.h - 6
            width: coupeTxt.implicitWidth + 12
            height: 16
            radius: 4
            color: Theme.ledJaune
            z: 30
            Text {
                id: coupeTxt
                anchors.centerIn: parent
                text: Langue.t("TROP LARGE : PASSE À LA LIGNE")
                color: Theme.encre
                font.family: Theme.policeMono
                font.pixelSize: 9
                font.letterSpacing: 1
            }
        }
    }
    // Le module qu'on tient, sous le pointeur
    Rectangle {
        id: fantome
        visible: hub.glisse !== ""
        x: hub.pointeur.x - 24
        y: hub.pointeur.y - 14
        width: txtFantome.implicitWidth + 30
        height: 30
        radius: 8
        color: Theme.accent
        z: 50
        border.width: 1
        border.color: Theme.accentFonce
        Text {
            id: txtFantome
            anchors.centerIn: parent
            text: "⠿ " + (hub.glisse ? Langue.t(Disposition.CATALOGUE[hub.glisse].nom) : "")
            color: Theme.surAccent
            font.family: Theme.policeMono
            font.pixelSize: 12
            font.weight: Font.DemiBold
            font.letterSpacing: 1.5
        }
    }
}
