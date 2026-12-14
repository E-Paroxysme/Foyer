// Géré par Foyer. Module « fenêtres » du hub : icônes (petit), liste (normal), vignettes (grand).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "Disposition.js" as Disposition

ColumnLayout {
    id: contenuMod
    required property var hub
    required property var mod          // le ModuleHub qui le contient (cran, largeur)
    Layout.fillWidth: true
    spacing: 0
    ColumnLayout {
        visible: !hub.enRecherche
        Layout.fillWidth: true
        spacing: 4

        Text {
            visible: hub.fenetres.length === 0
            text: Theme.retro ? Langue.t("Aucune fenêtre ouverte").toUpperCase() : Langue.t("Aucune fenêtre ouverte")
            color: Theme.paleModule
            font.family: Theme.retro ? Theme.policeEtiquette : Theme.police
            font.pixelSize: Theme.retro ? 10 : 13
            font.letterSpacing: Theme.retro ? 1.5 : 0
            Layout.leftMargin: 6
        }

        // Disposition « segments » : un sélecteur filtre par bureau
        Rectangle {
            visible: hub.modeBureaux === "segments" && hub.fenetres.length > 0
            Layout.preferredHeight: 34
            Layout.preferredWidth: rangSegments.implicitWidth + 6
            radius: 10
            color: Theme.bouton
            Row {
                id: rangSegments
                anchors.centerIn: parent
                spacing: 2
                Repeater {
                    model: [0].concat(hub.bureauxOuverts())
                    delegate: Rectangle {
                        required property var modelData
                        width: etiquetteSeg.implicitWidth + 26
                        height: 28
                        radius: 8
                        color: hub.segment === modelData ? Theme.voile(0.18) : "transparent"
                        Text {
                            id: etiquetteSeg
                            anchors.centerIn: parent
                            text: parent.modelData === 0 ? Langue.t("Tous") : Langue.t("Bureau ") + parent.modelData
                            color: Theme.texte
                            font.family: Theme.police
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: hub.segment = parent.modelData
                        }
                    }
                }
            }
        }

        // Petit : les icônes seulement (clic : y aller ; clic du milieu : fermer)
        // Rangées d'icônes centrées dans la carte, la dernière aussi
        GrilleCentree {
            id: grilleIcones
            visible: mod.cran === 0
            Layout.fillWidth: true
            colonnes: Math.max(1, Math.min(hub.fenetresVisibles.length, Math.floor((width + 6) / 50)))
            nombre: mod.cran === 0 ? hub.fenetresVisibles.length : 0
            largeurCase: 44
            espaceH: 6
            espaceV: 6
            Repeater {
                model: mod.cran === 0 ? hub.fenetresVisibles : []
                delegate: Rectangle {
                    id: icoFen
                    required property var modelData
                    required property int index
                    readonly property var entree: DesktopEntries.heuristicLookup(modelData.fenetre.appId)
                    readonly property bool choisie: hub.curseur === hub.nbTuiles + index
                    x: grilleIcones.xDe(index)
                    y: grilleIcones.yDe(index)
                    width: 44
                    height: 44
                    implicitHeight: 44
                    radius: 12
                    color: choisie ? Theme.carteChoisie : (zoneIco.containsMouse ? Theme.carteChoisie : Theme.fondCreux)
                    border.width: choisie || modelData.fenetre.activated ? 2 : 1
                    border.color: choisie || modelData.fenetre.activated ? Theme.accent : Theme.bordModule
                    Image {
                        id: imgFen
                        anchors.centerIn: parent
                        width: 26
                        height: 26
                        source: hub.chemin(icoFen.entree ? icoFen.entree.icon : icoFen.modelData.fenetre.appId)
                        sourceSize.width: 26
                        sourceSize.height: 26
                    }
                    // Pas d'icône : l'initiale de l'appli (sinon la case reste vide)
                    Text {
                        visible: imgFen.status !== Image.Ready
                        anchors.centerIn: parent
                        text: ((icoFen.entree ? icoFen.entree.name : "") || icoFen.modelData.fenetre.appId || "?").charAt(0).toUpperCase()
                        color: Theme.retro ? Theme.encreModule : Theme.texte
                        font.family: Theme.policeMono
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        visible: icoFen.modelData.bureau > 0
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 2
                        width: 14
                        height: 14
                        radius: 4
                        color: Theme.retro ? Theme.toucheSombre : Theme.bouton
                        Text {
                            anchors.centerIn: parent
                            text: icoFen.modelData.bureau
                            color: Theme.surSombre
                            font.family: Theme.policeMono
                            font.pixelSize: 9
                        }
                    }
                    MouseArea {
                        id: zoneIco
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.MiddleButton) {
                                icoFen.modelData.fenetre.close();
                                return;
                            }
                            hub.montrerFenetre(icoFen.modelData.fenetre);
                            hub.ouvert = false;
                        }
                    }
                }
            }
        }

        // Grand : vignettes des fenêtres
        GridLayout {
            id: grilleVignettes
            visible: mod.cran === 2
            Layout.fillWidth: true
            columns: Math.max(2, Math.floor((width + 10) / 200))
            columnSpacing: 10
            rowSpacing: 10
            Repeater {
                model: mod.cran === 2 ? hub.fenetresVisibles : []
                delegate: Rectangle {
                    id: vign
                    required property var modelData
                    required property int index
                    readonly property var entree: DesktopEntries.heuristicLookup(modelData.fenetre.appId)
                    readonly property bool choisie: hub.curseur === hub.nbTuiles + index
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: (grilleVignettes.width / grilleVignettes.columns) * 0.56 + 34
                    radius: Theme.retro ? 12 : Theme.arrondiLigne
                    color: choisie || zoneVign.containsMouse ? Theme.carteChoisie : Theme.fondModule
                    border.width: choisie ? 2 : 1
                    border.color: choisie || zoneVign.containsMouse ? Theme.accent : Theme.bordModule
                    Rectangle {
                        id: cadreVign
                        x: 6
                        y: 6
                        width: parent.width - 12
                        height: parent.height - 40
                        radius: 7
                        clip: true
                        color: Theme.retro ? Theme.creux : Qt.rgba(0, 0, 0, 0.3)
                        ScreencopyView {
                            anchors.centerIn: parent
                            constraintSize: Qt.size(cadreVign.width, cadreVign.height)
                            captureSource: hub.ouvert && hub.vue === "accueil" ? vign.modelData.fenetre : null
                            live: false
                            paintCursor: false
                        }
                    }
                    RowLayout {
                        x: 8
                        y: parent.height - 30
                        width: parent.width - 12
                        height: 26
                        spacing: 6
                        Image {
                            Layout.preferredWidth: 16
                            Layout.preferredHeight: 16
                            source: hub.chemin(vign.entree ? vign.entree.icon : vign.modelData.fenetre.appId)
                            sourceSize.width: 16
                            sourceSize.height: 16
                        }
                        Text {
                            Layout.fillWidth: true
                            text: vign.modelData.fenetre.title || vign.modelData.fenetre.appId
                            color: Theme.encreModule
                            font.family: Theme.police
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                        Text {
                            visible: vign.modelData.bureau > 0
                            text: vign.modelData.bureau
                            color: Theme.paleModule
                            font.family: Theme.policeMono
                            font.pixelSize: 10
                        }
                    }
                    MouseArea {
                        id: zoneVign
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.MiddleButton) {
                                vign.modelData.fenetre.close();
                                return;
                            }
                            hub.montrerFenetre(vign.modelData.fenetre);
                            hub.ouvert = false;
                        }
                    }
                }
            }
        }

        Repeater {
            model: mod.cran === 1 ? hub.fenetresVisibles : []
            delegate: ColumnLayout {
                id: ligne
                required property var modelData
                required property int index
                readonly property var fenetre: modelData.fenetre
                readonly property var entree: DesktopEntries.heuristicLookup(fenetre.appId)
                readonly property bool choisie: hub.curseur === hub.nbTuiles + index
                readonly property bool nouveauBureau: index === 0 || hub.fenetresVisibles[index - 1].bureau !== modelData.bureau
                Layout.fillWidth: true
                spacing: 4

                // Titre de groupe : en rétro, étiquette en capitales comme « BUREAUX »
                Text {
                    visible: hub.modeBureaux === "titres" && ligne.nouveauBureau
                    text: Theme.retro ? hub.nomBureau(ligne.modelData.bureau).toUpperCase() : hub.nomBureau(ligne.modelData.bureau)
                    color: Theme.retro ? Theme.paleModule : Theme.discret
                    font.family: Theme.retro ? Theme.policeEtiquette : Theme.police
                    font.pixelSize: Theme.retro ? 10 : 12
                    font.letterSpacing: Theme.retro ? 1.5 : 0
                    font.weight: Theme.retro ? Font.Normal : Font.DemiBold
                    Layout.leftMargin: 6
                    Layout.topMargin: ligne.index === 0 ? 0 : 8
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    radius: Theme.arrondiLigne
                    color: ligne.choisie ? Theme.carteChoisie : (zoneFenetre.containsMouse ? Theme.carte : "transparent")
                    border.width: ligne.choisie ? 2 : 0
                    border.color: Theme.accent

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: hub.modeBureaux === "badges" ? 6 : 10
                        anchors.rightMargin: 6
                        spacing: 12
                        Rectangle {
                            visible: hub.modeBureaux === "badges"
                            Layout.preferredWidth: 30
                            Layout.preferredHeight: 30
                            radius: 9
                            readonly property bool actuel: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === ligne.modelData.bureau
                            color: actuel ? Theme.accent : Theme.bouton
                            Text {
                                anchors.centerIn: parent
                                text: ligne.modelData.bureau > 0 ? ligne.modelData.bureau : "·"
                                color: parent.actuel ? Theme.surAccent : Theme.discret
                                font.family: Theme.police
                                font.pixelSize: 13
                                font.weight: Font.Bold
                            }
                        }
                        Item {
                            Layout.preferredWidth: 24
                            Layout.preferredHeight: 24
                            Image {
                                id: imgLigne
                                anchors.fill: parent
                                source: hub.chemin(ligne.entree ? ligne.entree.icon : ligne.fenetre.appId)
                                sourceSize.width: 24
                                sourceSize.height: 24
                            }
                            Text {
                                visible: imgLigne.status !== Image.Ready
                                anchors.centerIn: parent
                                text: ((ligne.entree ? ligne.entree.name : "") || ligne.fenetre.appId || "?").charAt(0).toUpperCase()
                                color: Theme.retro ? Theme.encreModule : Theme.texte
                                font.family: Theme.policeMono
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                        }
                        Text {
                            text: ligne.fenetre.title || ligne.fenetre.appId
                            color: Theme.retro ? (ligne.fenetre.activated ? Theme.encreModule : Theme.paleModule) : (ligne.fenetre.activated ? Theme.texte : Theme.discret)
                            font.family: Theme.police
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Bouton {
                            visible: !Theme.retro
                            icone: "fermer"
                            rond: true
                            survol: Qt.rgba(Theme.alerte.r, Theme.alerte.g, Theme.alerte.b, 0.35)
                            z: 2
                            onClic: ligne.fenetre.close()
                        }
                        // Rétro : petite croix discrète, rouge au survol (comme le ✕ des tuiles)
                        Item {
                            visible: Theme.retro
                            z: 2
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                color: zoneFermer.containsMouse ? Theme.alerte : Theme.paleModule
                                font.pixelSize: 13
                            }
                            MouseArea {
                                id: zoneFermer
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ligne.fenetre.close()
                            }
                        }
                    }
                    MouseArea {
                        id: zoneFenetre
                        anchors.fill: parent
                        anchors.rightMargin: 44
                        hoverEnabled: true
                        onClicked: {
                            hub.montrerFenetre(ligne.fenetre);
                            hub.ouvert = false;
                        }
                    }
                }
            }
        }
    }
}
