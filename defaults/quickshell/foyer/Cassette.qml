// Géré par Foyer. Lecteur cassette (thème Atelier) : habillage du lecteur de
// musique. Marche avec toute appli qui se déclare au système (Spotify,
// LibreWolf/YouTube, VLC…) : les bobines tournent en lecture, la bande passe
// d'une bobine à l'autre au fil du morceau, l'afficheur montre le temps.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.Pipewire

RowLayout {
    id: k7
    property var lecteur: null
    property bool actif: true             // hub ouvert : sinon rien ne bouge
    // Taille du module : 0 afficheur et lecture seulement, 1 lecteur complet,
    // 2 grande cassette et titre qui défile. Étroit : la cassette et le volume
    // s'effacent d'eux-mêmes pour laisser la place à l'afficheur.
    property int cran: 1
    readonly property bool avecCassette: cran > 0 && width >= (cran === 2 ? 600 : 520)
    readonly property bool avecVolume: cran > 0 && width >= 430
    readonly property bool enLecture: !!(lecteur && lecteur.isPlaying)
    readonly property real duree: lecteur && lecteur.lengthSupported && lecteur.length > 0 ? lecteur.length : 0
    readonly property real position: lecteur && lecteur.positionSupported ? lecteur.position : 0
    readonly property real avance: duree > 0 ? Math.max(0, Math.min(1, position / duree)) : 0.35
    readonly property var sortie: Pipewire.defaultAudioSink
    spacing: 12

    PwObjectTracker {
        objects: [k7.sortie]
    }
    // La position n'est pas envoyée en continu : on la redemande chaque seconde.
    Timer {
        interval: 1000
        repeat: true
        running: k7.actif && k7.enLecture && k7.duree > 0
        onTriggered: if (k7.lecteur) k7.lecteur.positionChanged()
    }

    function mmss(s) {
        s = Math.max(0, Math.floor(s));
        return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0");
    }

    // ===== Module cassette =====
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: colK7.implicitHeight + 28
        radius: 16
        color: Theme.module
        border.width: 1
        border.color: Theme.moduleBord

        ColumnLayout {
            id: colK7
            x: 14
            y: 14
            width: parent.width - 28
            spacing: 10

            RowLayout {
                visible: k7.cran > 0
                Layout.fillWidth: true
                Text {
                    text: Langue.t("K7 · LECTEUR")
                    color: Theme.etiquette
                    font.family: Theme.policeMono
                    font.pixelSize: 10
                    font.letterSpacing: 2
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: k7.lecteur ? (k7.lecteur.identity || "").toUpperCase() : ""
                    color: Theme.etiquette
                    font.family: Theme.policeMono
                    font.pixelSize: 10
                    font.letterSpacing: 2
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                // La cassette elle-même
                Item {
                    id: boitier
                    visible: k7.avecCassette
                    Layout.preferredWidth: k7.cran === 2 ? 300 : 236
                    Layout.preferredHeight: k7.cran === 2 ? 160 : 126
                    readonly property real e: width / 300

                    Rectangle {
                        anchors.fill: parent
                        radius: 12
                        color: Theme.toucheHaut
                        border.width: 1.2
                        border.color: Qt.darker(Theme.toucheBord, 1.05)
                    }
                    Rectangle {
                        x: 14 * boitier.e
                        y: 10 * boitier.e
                        width: parent.width - 28 * boitier.e
                        height: 26 * boitier.e
                        radius: 4
                        color: Theme.accent
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 9
                            anchors.verticalCenter: parent.verticalCenter
                            text: Langue.t("FOYER · C-60")
                            color: Theme.surAccent
                            font.family: Theme.policeMono
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1.6
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 9
                            anchors.verticalCenter: parent.verticalCenter
                            text: "A"
                            color: Theme.surAccent
                            font.family: Theme.policeMono
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }
                    }
                    // Fenêtre et bobines
                    Rectangle {
                        id: fenetre
                        x: 62 * boitier.e
                        y: 48 * boitier.e
                        width: 176 * boitier.e
                        height: 66 * boitier.e
                        radius: height / 2
                        color: "#2a2926"
                        clip: true
                        Repeater {
                            model: 2
                            delegate: Item {
                                id: bobine
                                required property int index
                                readonly property real cx: (index === 0 ? 44 : 132) * boitier.e
                                readonly property real bande: (16 + 17 * (index === 0 ? 1 - k7.avance : k7.avance)) * boitier.e
                                Rectangle {
                                    x: bobine.cx - bobine.bande
                                    y: fenetre.height / 2 - bobine.bande
                                    width: bobine.bande * 2
                                    height: width
                                    radius: width / 2
                                    color: "#4a3426"
                                    Behavior on width {
                                        NumberAnimation { duration: 900 }
                                    }
                                }
                                Item {
                                    id: moyeu
                                    x: bobine.cx - width / 2
                                    y: fenetre.height / 2 - height / 2
                                    width: 30 * boitier.e
                                    height: width
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: width / 2
                                        color: "#efede8"
                                    }
                                    Repeater {
                                        model: 3
                                        delegate: Rectangle {
                                            id: dent
                                            required property int index
                                            x: moyeu.width / 2 - 1.5
                                            y: 2
                                            width: 3
                                            height: moyeu.height * 0.24
                                            radius: 1.5
                                            color: "#2a2926"
                                            transform: Rotation {
                                                origin.x: 1.5
                                                origin.y: moyeu.height / 2 - 2
                                                angle: dent.index * 120
                                            }
                                        }
                                    }
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 8 * boitier.e
                                        height: width
                                        radius: width / 2
                                        color: "#2a2926"
                                    }
                                    RotationAnimator on rotation {
                                        from: 0
                                        to: 360
                                        duration: 1800
                                        loops: Animation.Infinite
                                        running: k7.actif && k7.enLecture && Theme.animations
                                    }
                                }
                            }
                        }
                    }
                    // Bas de la cassette (guide de bande)
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.GeometryRenderer
                        ShapePath {
                            fillColor: Theme.toucheBas
                            strokeColor: Theme.toucheBord
                            strokeWidth: 1
                            startX: 96 * boitier.e; startY: boitier.height
                            PathLine { x: 110 * boitier.e; y: boitier.height - 26 * boitier.e }
                            PathLine { x: 190 * boitier.e; y: boitier.height - 26 * boitier.e }
                            PathLine { x: 204 * boitier.e; y: boitier.height }
                        }
                    }
                }

                // Afficheur et commandes
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: k7.cran === 0 ? 50 : (k7.cran === 2 ? 74 : 58)
                        radius: 8
                        color: Theme.afficheur
                        border.width: 1
                        border.color: Qt.darker(Theme.afficheur, 1.25)
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            anchors.topMargin: 4
                            anchors.bottomMargin: 4
                            spacing: 0
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: (k7.enLecture ? "▶ " : "❚❚ ") + (k7.duree > 0 ? k7.mmss(k7.position) : "--:--")
                                    color: Theme.encreAfficheur
                                    font.family: Theme.policeAfficheur
                                    font.pixelSize: 22
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: k7.duree > 0 ? "-" + k7.mmss(k7.duree - k7.position) : ""
                                    color: Theme.encreAfficheur
                                    font.family: Theme.policeAfficheur
                                    font.pixelSize: 22
                                }
                            }
                            // Titre ; en grand, il défile s'il est trop long
                            Item {
                                id: bandeTitre
                                Layout.fillWidth: true
                                implicitHeight: titreK7.implicitHeight
                                clip: true
                                readonly property bool defile: k7.cran === 2 && titreK7.implicitWidth > width && k7.actif && !Theme.eco
                                Text {
                                    id: titreK7
                                    width: bandeTitre.defile ? implicitWidth : bandeTitre.width
                                    text: k7.lecteur ? [k7.lecteur.trackArtist, k7.lecteur.trackTitle].filter(s => s).join(" — ").toUpperCase() : Langue.t("PAS DE MUSIQUE")
                                    color: Theme.encreAfficheur
                                    font.family: Theme.policeAfficheur
                                    font.pixelSize: k7.cran === 2 ? 24 : 20
                                    elide: bandeTitre.defile ? Text.ElideNone : Text.ElideRight
                                    NumberAnimation on x {
                                        running: bandeTitre.defile
                                        loops: Animation.Infinite
                                        from: bandeTitre.width
                                        to: -titreK7.implicitWidth
                                        duration: Math.max(4000, (titreK7.implicitWidth + bandeTitre.width) * 14)
                                        onRunningChanged: if (!running) titreK7.x = 0
                                    }
                                }
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Touche {
                            Layout.fillWidth: true
                            implicitHeight: k7.cran === 0 ? 34 : 40
                            glyphe: "◀◀"
                            tailleIcone: 18
                            actif: !!(k7.lecteur && k7.lecteur.canGoPrevious)
                            onClic: k7.lecteur.previous()
                        }
                        Touche {
                            Layout.fillWidth: true
                            implicitHeight: k7.cran === 0 ? 34 : 40
                            glyphe: k7.enLecture ? "❚❚" : "▶"
                            tailleIcone: 18
                            accent: k7.enLecture
                            enfoncee: k7.enLecture
                            actif: !!(k7.lecteur && k7.lecteur.canTogglePlaying)
                            onClic: k7.lecteur.togglePlaying()
                        }
                        Touche {
                            Layout.fillWidth: true
                            implicitHeight: k7.cran === 0 ? 34 : 40
                            glyphe: "▶▶"
                            tailleIcone: 18
                            actif: !!(k7.lecteur && k7.lecteur.canGoNext)
                            onClic: k7.lecteur.next()
                        }
                        Touche {
                            visible: k7.cran > 0
                            Layout.fillWidth: true
                            implicitHeight: 40
                            glyphe: "■"
                            sombre: true
                            tailleIcone: 18
                            actif: !!(k7.lecteur && k7.lecteur.canControl)
                            onClic: k7.lecteur.stop()
                        }
                    }
                }
            }
        }
    }

    // ===== Module volume =====
    Rectangle {
        visible: k7.avecVolume
        Layout.preferredWidth: 150
        Layout.fillHeight: true
        radius: 16
        color: Theme.module
        border.width: 1
        border.color: Theme.moduleBord
        readonly property bool muet: !!(k7.sortie && k7.sortie.audio && k7.sortie.audio.muted)
        readonly property real volume: k7.sortie && k7.sortie.audio ? Math.round(k7.sortie.audio.volume * 100) : 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: Langue.t("VOLUME")
                    color: Theme.etiquette
                    font.family: Theme.policeMono
                    font.pixelSize: 10
                    font.letterSpacing: 2
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: parent.parent.parent.muet ? "0" : parent.parent.parent.volume
                    color: Theme.encre
                    font.family: Theme.policeMono
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }
            }
            Molette {
                Layout.alignment: Qt.AlignHCenter
                taille: 96
                valeur: parent.parent.volume
                coupee: parent.parent.muet
                onChanger: v => {
                    if (k7.sortie && k7.sortie.audio) {
                        k7.sortie.audio.muted = false;
                        k7.sortie.audio.volume = v / 100;
                    }
                }
            }
            Touche {
                Layout.alignment: Qt.AlignHCenter
                implicitHeight: 30
                texte: Langue.t("MUET")
                tailleTexte: 10
                led: true
                allumee: parent.parent.muet
                arrondi: 8
                onClic: if (k7.sortie && k7.sortie.audio) k7.sortie.audio.muted = !k7.sortie.audio.muted
            }
        }
    }
}
