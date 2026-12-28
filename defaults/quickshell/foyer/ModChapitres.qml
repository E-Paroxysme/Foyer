// Géré par Foyer. Module « chapitres » du hub : les nouveaux chapitres de tes
// séries (bin/foyer-chapitres). Ce qui compte, c'est qu'il y en ait un : pas de
// date. Petit : une ligne ; normal : trois vignettes ; grand : une liste.
// Clic : le chapitre s'ouvre et passe en lu.
import QtQuick
import QtQuick.Layouts

CadreModule {
    id: mod
    property int cran: 1
    required property var donnees
    readonly property var liste: donnees.triees
    readonly property bool actif: donnees.reglages.actif === true

    titre: cran === 0 ? "" : Langue.t("CHAPITRES")
    detail: donnees.nouveaux > 0 && cran > 0 ? donnees.nouveaux + (donnees.nouveaux > 1 ? Langue.t(" NOUVEAUX") : Langue.t(" NOUVEAU")) : ""
    marge: cran === 0 ? 10 : 14
    cliquable: actif                        // titre : le tableau des séries
    onOuvrir: Bureau.panneauChapitres = true

    // Pas encore activé, ou pas de série : dire quoi faire
    Text {
        visible: !mod.actif || mod.donnees.reglages.series.length === 0
        Layout.fillWidth: true
        text: !mod.actif ? Langue.t("À activer dans Réglages › Hub et bureaux.") : Langue.t("Clique ici pour choisir tes séries.")
        color: mod.pale
        font.family: Theme.police
        font.pixelSize: 12
        wrapMode: Text.WordWrap
        MouseArea { anchors.fill: parent; enabled: mod.actif; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: Bureau.panneauChapitres = true }
    }
    // Petit : une ligne
    RowLayout {
        visible: mod.actif && mod.cran === 0 && mod.donnees.reglages.series.length > 0
        Layout.fillWidth: true
        spacing: 8
        Rectangle { width: 8; height: 8; radius: 4; color: mod.donnees.nouveaux > 0 ? Theme.accent : mod.pale }
        Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: mod.donnees.nouveaux > 0 ? mod.donnees.nouveaux + (mod.donnees.nouveaux > 1 ? Langue.t(" nouveaux chapitres") : Langue.t(" nouveau chapitre")) + " · " + (mod.liste[0] || { serie: "" }).serie
                                           : Langue.t("Pas de nouveau chapitre")
            color: mod.encre
            font.family: Theme.police
            font.pixelSize: 12
            // Clic : le plus récent des nouveaux
            MouseArea {
                anchors.fill: parent
                enabled: mod.donnees.nouveaux > 0
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: mod.donnees.lire(mod.liste[0].id)
            }
        }
    }
    // Normal : trois vignettes ; grand : une liste
    GridLayout {
        visible: mod.actif && mod.cran > 0 && mod.liste.length > 0
        Layout.fillWidth: true
        columns: mod.cran === 1 ? 3 : 1
        rowSpacing: 6
        columnSpacing: 8
        Repeater {
            model: mod.liste.slice(0, mod.cran === 1 ? 3 : 6)
            delegate: Rectangle {
                id: case_
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: mod.cran === 1 ? 54 : 40
                radius: Theme.arrondiLigne
                readonly property bool neuf: !modelData.lu && !modelData.ancien
                color: zone.containsMouse ? Theme.voile(0.10) : (neuf ? Theme.voile(0.07) : Theme.voile(0.03))
                border.width: neuf ? 1 : 0
                border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
                Rectangle {
                    id: lettre
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26; height: 26; radius: 8
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, case_.modelData.lu ? 0.12 : 0.25)
                    Text { anchors.centerIn: parent; text: String(case_.modelData.serie).charAt(0).toUpperCase(); color: Theme.accent; font.family: Theme.police; font.pixelSize: 13; font.weight: Font.Bold }
                }
                Column {
                    anchors { left: lettre.right; leftMargin: 8; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Text { width: parent.width; elide: Text.ElideRight; text: case_.modelData.serie; color: mod.encre; opacity: case_.modelData.lu ? 0.6 : 1; font.family: Theme.police; font.pixelSize: 12; font.weight: Font.DemiBold }
                    Text { width: parent.width; elide: Text.ElideRight; text: case_.modelData.chapitre; color: mod.pale; font.family: Theme.police; font.pixelSize: 11 }
                }
                MouseArea {
                    id: zone
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mod.donnees.lire(case_.modelData.id)
                }
            }
        }
    }
}
