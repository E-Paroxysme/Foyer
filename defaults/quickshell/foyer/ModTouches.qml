// Géré par Foyer. Touches épinglées du hub (applications, dossiers, actions) : touches à LED en Atelier, tuiles sinon.
// Contenu du module ; le cadre (ModuleHub : taille, glisser-déposer) reste dans Hub.qml.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "Disposition.js" as Disposition

ColumnLayout {
    id: contenuMod
    required property var hub
    required property var mod          // le ModuleHub qui le contient (cran, largeur, style…)
    Layout.fillWidth: true
    spacing: 0
    GrilleCentree {
        id: grilleRetro
        visible: Theme.retro && hub.tuiles.length > 0
        objectName: "grilleRetro"
        Layout.fillWidth: true
        colonnes: hub.colonnes
        nombre: hub.tuiles.length
        largeurCase: Math.max(40, (mod.width - 10 * (hub.colonnes - 1)) / hub.colonnes)
        Repeater {
            model: hub.tuiles
            delegate: Item {
                id: touchetuile
                required property var modelData
                required property int index
                readonly property string icone: hub.iconeTuile(modelData)
                readonly property string cible: ((modelData.action || {}).cible || "").toLowerCase()
                readonly property bool ouverte: (modelData.action || {}).type === "app" && hub.fenetres.some(f => {
                    const id = (f.fenetre.appId || "").toLowerCase();
                    return id !== "" && (id === touchetuile.cible || touchetuile.cible.endsWith(id) || id.endsWith(touchetuile.cible));
                })
                x: grilleRetro.xDe(index)
                y: grilleRetro.yDe(index)
                width: grilleRetro.case_
                implicitHeight: colTouche.implicitHeight
                opacity: hub.tuileGlissee === index && hub.genreGlisse === "tuile" ? 0.4 : 1
                ColumnLayout {
                id: colTouche
                width: parent.width
                spacing: 7
                Touche {
                    Layout.fillWidth: true
                    Layout.preferredHeight: [48, 72, 88][mod.cran]
                    initiale: (touchetuile.modelData.nom || "?").charAt(0).toUpperCase()
                    arrondi: 14
                    led: true
                    allumee: touchetuile.ouverte
                    choisie: hub.curseur === touchetuile.index
                    sombre: (touchetuile.modelData.action || {}).type === "commande"
                    image: hub.estGlyphe(touchetuile.icone) ? "" : hub.chemin(touchetuile.icone)
                    glyphe: hub.estGlyphe(touchetuile.icone) ? touchetuile.icone : ""
                    tailleIcone: [28, 40, 46][mod.cran]     // icônes d'applis : bien lisibles dans la touche
                    onClic: {
                        hub.lancerTuile(touchetuile.modelData);
                        hub.ouvert = false;
                    }
                }
                Text {
                    visible: mod.cran > 0
                    Layout.preferredWidth: grilleRetro.case_
                    horizontalAlignment: Text.AlignHCenter
                    text: Langue.t(touchetuile.modelData.nom || "").toUpperCase()
                    color: Theme.etiquette
                    font.family: Theme.policeMono
                    font.pixelSize: mod.cran === 2 ? 11 : 10
                    font.letterSpacing: 0.5
                    // Deux lignes au plus : « METTRE À JOUR » ne se coupe plus
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    lineHeight: 0.95
                    elide: Text.ElideRight
                }
                }
                TuileEdition {
                    anchors.fill: parent
                    racine: hub
                    index: touchetuile.index
                    grille: grilleRetro
                }
            }
        }
    }

    // Tuiles
    GrilleCentree {
        id: grilleNormale
        visible: !Theme.retro && hub.tuiles.length > 0
        Layout.fillWidth: true
        colonnes: hub.colonnes
        nombre: hub.tuiles.length
        espaceH: 8
        espaceV: 8

        Repeater {
            model: hub.tuiles
            delegate: Rectangle {
                id: tuile
                required property var modelData
                required property int index
                readonly property bool choisie: hub.curseur === index
                readonly property string icone: hub.iconeTuile(modelData)
                x: grilleNormale.xDe(index)
                y: grilleNormale.yDe(index)
                width: grilleNormale.case_
                height: [64, 96, 120][mod.cran]
                implicitHeight: height
                opacity: hub.tuileGlissee === index && hub.genreGlisse === "tuile" ? 0.4 : 1
                radius: Theme.arrondiCarte
                color: choisie ? Theme.carteChoisie : Theme.carte
                border.width: choisie || zoneTuile.containsMouse ? 2 : 1
                border.color: choisie || zoneTuile.containsMouse ? Theme.accent : Theme.trait
                scale: zoneTuile.containsMouse ? 1.03 : 1
                Behavior on scale {
                    NumberAnimation { duration: 160 }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 9
                    Item {
                        readonly property real cote: [30, 44, 54][mod.cran]
                        width: cote
                        height: cote
                        anchors.horizontalCenter: parent.horizontalCenter
                        Text {
                            anchors.centerIn: parent
                            visible: hub.estGlyphe(tuile.icone)
                            text: tuile.icone
                            color: Theme.texte
                            font.pixelSize: 30
                        }
                        Image {
                            id: imageTuile
                            anchors.fill: parent
                            visible: !hub.estGlyphe(tuile.icone)
                            source: visible ? hub.chemin(tuile.icone) : ""
                            sourceSize.width: 54
                            sourceSize.height: 54
                        }
                        Rectangle {
                            anchors.fill: parent
                            visible: !hub.estGlyphe(tuile.icone) && imageTuile.status !== Image.Ready
                            radius: 12
                            color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                            Text {
                                anchors.centerIn: parent
                                text: (tuile.modelData.nom || "?").charAt(0).toUpperCase()
                                color: Theme.accentTexte
                                font.family: Theme.police
                                font.pixelSize: 20
                                font.weight: Font.Bold
                            }
                        }
                    }
                    Text {
                        visible: mod.cran > 0
                        width: tuile.width - 10
                        horizontalAlignment: Text.AlignHCenter
                        text: Langue.t(tuile.modelData.nom || "")
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        // Nom trop long : plus petit (jusqu'à 9 px) avant d'être coupé
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 9
                        elide: Text.ElideRight
                    }
                }
                MouseArea {
                    id: zoneTuile
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        hub.lancerTuile(tuile.modelData);
                        hub.ouvert = false;
                    }
                }
                TuileEdition {
                    anchors.fill: parent
                    racine: hub
                    index: tuile.index
                    grille: grilleNormale
                }
            }
        }
    }
}
