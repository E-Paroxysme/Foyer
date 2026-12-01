// Géré par Foyer. Mixeur (thème Atelier) : une tranche par source de son —
// sortie générale, micro, puis chaque application qui joue. Fader à glisser
// (ou molette de la souris), touche M pour couper.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire

Item {
    id: mixeur
    property bool actif: false
    signal fermer
    implicitHeight: colonne.implicitHeight

    readonly property var applis: Pipewire.nodes.values.filter(n => n.audio && n.isStream
        && (n.properties || {})["media.class"] === "Stream/Output/Audio"
        && !String((n.properties || {})["application.name"] || "").toLowerCase().includes("cava"))
    readonly property var voies: [
        { noeud: Pipewire.defaultAudioSink, nom: Langue.t("SORTIE"), maitre: true },
        { noeud: Pipewire.defaultAudioSource, nom: Langue.t("MICRO"), maitre: false }
    ].filter(v => v.noeud).concat(applis.map(n => ({
        noeud: n,
        nom: String((n.properties || {})["application.name"] || n.description || n.name || Langue.t("APPLI")).toUpperCase(),
        maitre: false
    })))

    PwObjectTracker {
        objects: mixeur.actif ? mixeur.voies.map(v => v.noeud) : []
    }

    function ouvrir() {
        forceActiveFocus();
    }
    Keys.onEscapePressed: mixeur.fermer()

    ColumnLayout {
        id: colonne
        width: parent.width
        spacing: 14

        EnteteVue {
            Layout.fillWidth: true
            titre: Langue.t("MIXEUR")
            detail: mixeur.applis.length === 0 ? Langue.t("AUCUNE APPLI NE JOUE") : mixeur.applis.length + (mixeur.applis.length > 1 ? Langue.t(" APPLIS") : Langue.t(" APPLI"))
            onRetour: mixeur.fermer()
        }

        Flickable {
            Layout.fillWidth: true
            Layout.preferredHeight: 330
            contentWidth: rangee.implicitWidth
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Row {
                id: rangee
                spacing: 10
                Repeater {
                    model: mixeur.voies
                    delegate: Rectangle {
                        id: voie
                        required property var modelData
                        readonly property var audio: modelData.noeud ? modelData.noeud.audio : null
                        readonly property real volume: audio ? Math.round(Math.min(1.5, audio.volume) * 100) : 0
                        readonly property bool muet: !!(audio && audio.muted)
                        readonly property bool maitre: modelData.maitre
                        width: Math.max(96, Math.min(124, (mixeur.width - 10 * (Math.min(6, mixeur.voies.length) - 1)) / Math.min(6, mixeur.voies.length)))
                        height: 330
                        radius: 14
                        color: maitre ? Theme.toucheSombre : Theme.module
                        border.width: 1
                        border.color: maitre ? "#1a1918" : Theme.moduleBord
                        readonly property color encre: maitre ? "#f2f0ea" : Theme.encre

                        function regler(v) {
                            if (!audio)
                                return;
                            audio.muted = false;
                            audio.volume = Math.max(0, Math.min(100, v)) / 100;
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 10
                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: voie.modelData.nom
                                color: voie.encre
                                font.family: Theme.policeMono
                                font.pixelSize: 10
                                font.letterSpacing: 1.2
                                elide: Text.ElideRight
                            }
                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.fillHeight: true
                                spacing: 10
                                // Niveau réglé, en LED
                                Bargraphe {
                                    Layout.preferredWidth: 6
                                    Layout.fillHeight: true
                                    vertical: true
                                    segments: 14
                                    sombre: true
                                    valeur: voie.muet ? 0 : voie.volume / 100
                                }
                                // Fader
                                Item {
                                    id: rail
                                    Layout.preferredWidth: 36
                                    Layout.fillHeight: true
                                    readonly property real course: height - 22
                                    Rectangle {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        y: 4
                                        width: 6
                                        height: parent.height - 8
                                        radius: 3
                                        color: Theme.ecranLed
                                    }
                                    Rectangle {
                                        id: curseur
                                        x: 2
                                        y: rail.course * (1 - Math.min(100, voie.volume) / 100)
                                        width: 32
                                        height: 22
                                        radius: 5
                                        border.width: 1
                                        border.color: Theme.toucheBord
                                        gradient: Gradient {
                                            GradientStop { position: 0; color: Theme.toucheHaut }
                                            GradientStop { position: 1; color: Theme.toucheBas }
                                        }
                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: 18
                                            height: 2
                                            color: voie.maitre ? Theme.accent : Theme.encre
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.SizeVerCursor
                                        onPressed: mouse => voie.regler(100 * (1 - (mouse.y - 11) / rail.course))
                                        onPositionChanged: mouse => {
                                            if (pressed)
                                                voie.regler(100 * (1 - (mouse.y - 11) / rail.course));
                                        }
                                        onWheel: wheel => voie.regler(voie.volume + (wheel.angleDelta.y > 0 ? 3 : -3))
                                    }
                                }
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: voie.muet ? "—" : voie.volume
                                color: voie.encre
                                font.family: Theme.policeMono
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            Touche {
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: 48
                                implicitHeight: 30
                                arrondi: 7
                                texte: "M"
                                led: true
                                allumee: voie.muet
                                sombre: voie.maitre
                                onClic: if (voie.audio) voie.audio.muted = !voie.audio.muted
                            }
                        }
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: Langue.t("Les applications apparaissent ici pendant qu'elles jouent du son. Les LED montrent le niveau réglé.")
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }
    }
}
