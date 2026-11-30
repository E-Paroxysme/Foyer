// Géré par Foyer. Module calendrier du hub. Petit : la date et le prochain
// rendez-vous ; normal : le mois (un point les jours occupés) ; grand : le mois
// et les prochains rendez-vous. Clic : la vue calendrier complète.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

CadreModule {
    id: mod
    property int cran: 1
    property bool actif: false             // hub ouvert : on relit l'agenda
    property date maintenant: new Date()
    property var evenements: []
    readonly property string script: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-agenda"
    readonly property string aujourdhui: Qt.formatDate(maintenant, "yyyy-MM-dd")
    readonly property var aVenir: evenements
        .filter(e => e.date > aujourdhui || (e.date === aujourdhui && (e.journee || (e.fin || e.debut) >= Qt.formatTime(maintenant, "HH:mm"))))
        .sort((a, b) => (a.date + (a.debut || "00:00")).localeCompare(b.date + (b.debut || "00:00")))
    readonly property var joursOccupes: {
        const j = {};
        evenements.forEach(e => j[e.date] = true);
        return j;
    }
    readonly property var nomsMois: ["JANVIER", "FÉVRIER", "MARS", "AVRIL", "MAI", "JUIN", "JUILLET", "AOÛT", "SEPTEMBRE", "OCTOBRE", "NOVEMBRE", "DÉCEMBRE"]
    readonly property int decalage: (new Date(maintenant.getFullYear(), maintenant.getMonth(), 1).getDay() + 6) % 7
    readonly property int nbJours: new Date(maintenant.getFullYear(), maintenant.getMonth() + 1, 0).getDate()

    titre: cran === 0 ? "" : nomsMois[maintenant.getMonth()] + " " + maintenant.getFullYear()
    detail: cran > 0 && aVenir.length ? aVenir.length + " À VENIR" : ""
    cliquable: true
    marge: cran === 0 ? 10 : 14
    signal ouvrirVue
    onOuvrir: ouvrirVue()

    onActifChanged: if (actif) relire()
    Component.onCompleted: if (actif) relire()
    function relire() {
        lecture.running = false;
        lecture.command = [script, "mois", Qt.formatDate(maintenant, "yyyy-MM")];
        lecture.running = true;
    }
    Process {
        id: lecture
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    const caches = (d.agendas || []).filter(a => !a.visible).map(a => a.id);
                    mod.evenements = (d.evenements || []).filter(e => !caches.includes(e.agenda));
                } catch (e) {
                    mod.evenements = [];
                }
            }
        }
    }
    function texteRdv(e) {
        if (!e) return "";
        const jour = e.date === aujourdhui ? "" : (Qt.locale("fr_FR").toString(new Date(e.date + "T12:00"), "ddd d").replace(".", "") + " ");
        return jour + (e.journee ? "" : e.debut + " ") + e.titre;
    }

    // Petit : la date en grand et le prochain rendez-vous
    RowLayout {
        visible: mod.cran === 0
        Layout.fillWidth: true
        spacing: 12
        Rectangle {
            Layout.preferredWidth: 46
            Layout.preferredHeight: 50
            radius: 8
            color: Theme.retro ? Theme.toucheHaut : Theme.carteChoisie
            border.width: 1
            border.color: Theme.retro ? Theme.toucheBord : Theme.trait
            Rectangle {
                width: parent.width
                height: 14
                radius: 8
                color: Theme.accent
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 6; color: Theme.accent }
                Text {
                    anchors.centerIn: parent
                    text: Qt.locale("fr_FR").toString(mod.maintenant, "MMM").replace(".", "").toUpperCase()
                    color: Theme.surAccent
                    font.family: Theme.policeMono
                    font.pixelSize: 8
                    font.weight: Font.DemiBold
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 16
                text: mod.maintenant.getDate()
                color: mod.encre
                font.family: Theme.retro ? Theme.policeMono : Theme.police
                font.pixelSize: 24
                font.weight: Font.DemiBold
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                text: Qt.locale("fr_FR").toString(mod.maintenant, "dddd").toUpperCase()
                color: mod.pale
                font.family: Theme.policeMono
                font.pixelSize: 10
                font.letterSpacing: 1.5
            }
            Text {
                Layout.fillWidth: true
                text: mod.aVenir.length ? mod.texteRdv(mod.aVenir[0]) : "Rien de prévu"
                color: mod.encre
                font.family: Theme.police
                font.pixelSize: 13
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
        }
    }

    // Normal et grand : le mois
    Grid {
        id: grille
        visible: mod.cran > 0
        Layout.fillWidth: true
        columns: 7
        readonly property real cote: Math.min(30, width / 7)
        Repeater {
            model: ["L", "M", "M", "J", "V", "S", "D"]
            delegate: Text {
                required property string modelData
                width: grille.width / 7
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: mod.pale
                font.family: Theme.policeMono
                font.pixelSize: 9
                bottomPadding: 3
            }
        }
        Repeater {
            model: mod.decalage + mod.nbJours
            delegate: Item {
                required property int index
                readonly property int jour: index - mod.decalage + 1
                readonly property string cleJour: Qt.formatDate(new Date(mod.maintenant.getFullYear(), mod.maintenant.getMonth(), jour), "yyyy-MM-dd")
                readonly property bool cejour: jour === mod.maintenant.getDate()
                width: grille.width / 7
                height: mod.cran === 2 ? 24 : 22
                Rectangle {
                    visible: parent.jour > 0 && parent.cejour
                    anchors.centerIn: parent
                    width: 22
                    height: 20
                    radius: 6
                    color: Theme.accent
                }
                Text {
                    visible: parent.jour > 0
                    anchors.centerIn: parent
                    text: parent.jour
                    color: parent.cejour ? Theme.surAccent : mod.encre
                    font.family: Theme.policeMono
                    font.pixelSize: 11
                    font.weight: parent.cejour ? Font.Bold : Font.Normal
                }
                Rectangle {
                    visible: parent.jour > 0 && !!mod.joursOccupes[parent.cleJour] && !parent.cejour
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    width: 4
                    height: 4
                    radius: 2
                    color: Theme.accent
                }
            }
        }
    }

    // Normal : le prochain ; grand : les 4 prochains
    Repeater {
        model: mod.cran === 0 ? [] : mod.aVenir.slice(0, mod.cran === 2 ? 4 : 1)
        delegate: RowLayout {
            required property var modelData
            Layout.fillWidth: true
            spacing: 8
            Rectangle {
                Layout.preferredWidth: 3
                Layout.preferredHeight: 16
                radius: 1.5
                color: Theme.accent
            }
            Text {
                Layout.fillWidth: true
                text: mod.texteRdv(modelData)
                color: mod.encre
                font.family: Theme.police
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
    }
    Text {
        visible: mod.cran === 2 && mod.aVenir.length === 0
        text: "Aucun rendez-vous à venir ce mois-ci"
        color: mod.pale
        font.family: Theme.police
        font.pixelSize: 12
    }
}
