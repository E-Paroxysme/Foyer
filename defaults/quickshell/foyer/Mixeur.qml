// Géré par Foyer. Mixeur (thème Atelier) : une tranche par source de son —
// sortie générale, micro, chaque application qui joue, puis chaque groupe
// d'enceintes Sonos du réseau (bin/foyer-sonos). Fader à glisser (ou molette
// de la souris), touche M pour couper.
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
    }))).concat(groupesSonos.map(g => ({
        noeud: null,
        sonos: g.coordinateur,
        nom: String(g.nom).toUpperCase(),
        maitre: false
    })))

    PwObjectTracker {
        objects: mixeur.actif ? mixeur.voies.filter(v => v.noeud).map(v => v.noeud) : []
    }

    // --- Enceintes Sonos ----------------------------------------------------------
    // Deux propriétés : la liste des groupes (change rarement : refaire les
    // tranches couperait un fader en cours de glisser) et leur état (volume,
    // coupé), relu toutes les 4 s tant que le mixeur est ouvert.
    readonly property string outilSonos: Foyer.dossier + "/bin/foyer-sonos"
    property var groupesSonos: []
    property var etatSonos: ({})
    Commande {
        id: lectureSonos
        nom: "enceintes Sonos"
        commande: [mixeur.outilSonos, "etat"]
        actif: mixeur.actif
        auDemarrage: true
        intervalle: 4000
        delai: 15000
        silencieux: true          // pas d'enceinte, réseau public : rien d'anormal
        onResultat: d => {
            const groupes = (d.groupes || []).filter(g => g.joignable);
            const cle = groupes.map(g => g.coordinateur + "=" + g.nom).join("|");
            if (cle !== mixeur.groupesSonos.map(g => g.coordinateur + "=" + g.nom).join("|"))
                mixeur.groupesSonos = groupes;
            const etat = {};
            for (const g of groupes)
                etat[g.coordinateur] = { volume: g.volume, muet: g.muet };
            mixeur.etatSonos = etat;
        }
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
                        // Enceintes Sonos : volume gardé ici pendant le réglage, l'état
                        // relu ensuite (les enceintes répondent en quelques dizaines de ms)
                        readonly property string sonos: modelData.sonos || ""
                        readonly property var etatSonos: sonos ? (mixeur.etatSonos[sonos] || { volume: 0, muet: false }) : null
                        property int volumeSonos: etatSonos ? etatSonos.volume : 0
                        property bool muetSonos: etatSonos ? etatSonos.muet : false
                        onEtatSonosChanged: if (etatSonos && !actionSonos.enCours) { volumeSonos = etatSonos.volume; muetSonos = etatSonos.muet; }
                        readonly property real volume: sonos ? volumeSonos : audio ? Math.round(Math.min(1.5, audio.volume) * 100) : 0
                        readonly property bool muet: sonos ? muetSonos : !!(audio && audio.muted)
                        readonly property bool maitre: modelData.maitre
                        width: Math.max(96, Math.min(124, (mixeur.width - 10 * (Math.min(6, mixeur.voies.length) - 1)) / Math.min(6, mixeur.voies.length)))
                        height: 330
                        radius: 14
                        color: maitre ? Theme.toucheSombre : Theme.module
                        border.width: 1
                        border.color: maitre ? Theme.toucheSombreBord : Theme.moduleBord
                        readonly property color encre: maitre ? Theme.surSombre : Theme.encre

                        Commande {
                            id: actionSonos
                            nom: "volume Sonos"
                            format: "texte"
                            commande: [mixeur.outilSonos]
                        }
                        function couper() {
                            if (sonos) {
                                muetSonos = !muetSonos;
                                actionSonos.lancer(["muet", "--groupe", sonos]);
                            } else if (audio) {
                                audio.muted = !audio.muted;
                            }
                        }
                        function regler(v) {
                            if (sonos) {
                                // Pendant un glisser, une seule commande à la fois : la
                                // dernière valeur est envoyée à la fin de la précédente
                                volumeSonos = Math.round(Math.max(0, Math.min(100, v)));
                                muetSonos = false;
                                actionSonos.lancer(["volume", String(volumeSonos), "--groupe", sonos]);
                                return;
                            }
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
                            // Enceintes réseau : d'où vient la tranche
                            Text {
                                visible: voie.sonos !== ""
                                Layout.fillWidth: true
                                Layout.topMargin: -8
                                horizontalAlignment: Text.AlignHCenter
                                text: "SONOS"
                                color: voie.encre
                                opacity: 0.55
                                font.family: Theme.policeMono
                                font.pixelSize: 9
                                font.letterSpacing: 1.2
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
                                onClic: voie.couper()
                            }
                        }
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: Langue.t("Les applications apparaissent ici pendant qu'elles jouent du son, les enceintes Sonos du réseau à la suite. Les LED montrent le niveau réglé.")
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }
    }
}
