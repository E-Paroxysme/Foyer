// Géré par Foyer. Un module du hub (en-tête, recherche, cassette, météo…) :
// le hub le place (x, y, largeur) d'après disposition.json. En mode édition, il
// se couvre d'un cadre : barre pour le glisser, ✕ pour le ranger dans le tiroir,
// poignée du coin pour changer sa taille (vers le bas : petit / normal / grand ; vers la
// droite : part de la ligne quand il la partage).
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "Disposition.js" as Disposition

Item {
    id: m
    required property string cle
    required property var racine
    // Placé par le hub (absent = dans le tiroir)
    property bool place: false
    property real hauteurCase: height
    // Touches : la barre seule sert à glisser, le contenu reste vivant (réordonner).
    property bool contenuVivant: false
    default property alias contenu: colonne.data

    readonly property var taille: racine.tailleDe(cle)
    readonly property int cran: taille.h               // 0 petit, 1 normal, 2 grand
    readonly property int part: taille.l               // 1 à 3
    readonly property real hauteurContenu: colonne.implicitHeight
    readonly property bool edition: racine.edition
    readonly property var infos: Disposition.CATALOGUE[cle]
    readonly property bool partage: racine.voisinsDe(cle) > 1
    // Choisi au clavier (flèches) ; « tenu » : Entrée, les flèches le déplacent
    readonly property bool auClavier: racine.choisiClavier === cle
    readonly property bool tenu: auClavier && racine.tenuClavier

    // Visible dès qu'il est placé (sinon son contenu ne se mesure pas) ; un contenu
    // vide (lecteur sans musique) lui donne une hauteur nulle et le hub le saute.
    visible: place
    // En édition, le contenu descend un peu sous l'étiquette du cadre
    readonly property real retrait: edition ? 12 : 0
    height: edition ? Math.max(hauteurContenu + retrait, 64) : hauteurContenu
    opacity: racine.glisse === cle ? 0.35 : (racine.enRecherche && cle !== "recherche" && cle !== "entete" ? 0.45 : 1)
    Behavior on opacity {
        NumberAnimation { duration: Theme.duree * 0.6 }
    }
    z: racine.glisse === cle ? 0 : 1
    Behavior on x {
        enabled: m.racine.animerPlacement
        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
    }
    Behavior on y {
        enabled: m.racine.animerPlacement
        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
    }
    Behavior on width {
        enabled: m.racine.animerPlacement
        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
    }
    Component.onCompleted: racine.inscrire(cle, m)
    onHauteurContenuChanged: racine.replacer()
    onVisibleChanged: racine.replacer()

    ColumnLayout {
        id: colonne
        y: m.retrait
        width: parent.width
        spacing: 0
        enabled: !m.edition || m.contenuVivant
    }

    // Rien à montrer (lecteur sans musique…) : en édition, une case vide nommée.
    Rectangle {
        visible: m.edition && m.hauteurContenu === 0
        anchors.fill: parent
        radius: Theme.arrondiModule
        color: Theme.fondCreux
        Text {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 8
            width: parent.width - 24
            horizontalAlignment: Text.AlignHCenter
            text: m.cle === "cassette" ? Langue.t("Apparaît quand une musique joue") : Langue.t("Rien à montrer pour l'instant")
            color: Theme.paleModule
            font.family: Theme.policeEtiquette
            font.pixelSize: 11
            elide: Text.ElideRight
        }
    }

    // ===================== Cadre d'édition =====================
    Item {
        id: cadre
        visible: m.edition
        x: -4
        y: -4
        width: parent.width + 8
        // Toute la case de la ligne (les voisins plus hauts l'agrandissent)
        height: Math.max(parent.height, m.hauteurCase) + 8
        z: 20

        Rectangle {
            anchors.fill: parent
            radius: Theme.arrondiModule + 4
            color: m.contenuVivant ? "transparent" : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, zoneGlisse.containsMouse ? 0.10 : 0.04)
            border.width: m.auClavier ? 3 : (zoneGlisse.containsMouse || zoneBarre.containsMouse || m.racine.redim === m.cle ? 2 : 1.5)
            border.color: m.partage || zoneGlisse.containsMouse || zoneBarre.containsMouse ? Theme.accent : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55)
        }

        // Tout le module se glisse (sauf les touches : seulement la barre)
        MouseArea {
            id: zoneGlisse
            anchors.fill: parent
            enabled: !m.contenuVivant
            hoverEnabled: true
            preventStealing: true
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            onPressed: mouse => m.racine.debutGlisse(m.cle, zoneGlisse, mouse.x, mouse.y)
            onPositionChanged: mouse => {
                if (pressed)
                    m.racine.bougeGlisse(zoneGlisse, mouse.x, mouse.y);
            }
            onReleased: m.racine.finGlisse()
            onCanceled: m.racine.annulerGlisse()
        }

        // Étiquette : poignée, nom, taille
        Rectangle {
            id: barre
            x: 8
            y: -9
            height: 20
            width: Math.min(etiquette.implicitWidth + 22, parent.width - 50)
            radius: 6
            color: Theme.accent
            Text {
                id: etiquette
                anchors.verticalCenter: parent.verticalCenter
                x: 8
                width: parent.width - 14
                text: (m.tenu ? "✥ " : "⠿ ") + Langue.t(m.infos.nom) + " · " + (m.width < 280 ? (Langue.fr ? ["P", "N", "G"] : ["S", "M", "L"]) : [Langue.t("PETIT"), Langue.t("NORMAL"), Langue.t("GRAND")])[m.cran] + (m.partage ? " · ×" + m.part : "")
                color: Theme.surAccent
                font.family: Theme.policeMono
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.letterSpacing: 1
                elide: Text.ElideRight
            }
            MouseArea {
                id: zoneBarre
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: mouse => m.racine.debutGlisse(m.cle, zoneBarre, mouse.x, mouse.y)
                onPositionChanged: mouse => {
                    if (pressed)
                        m.racine.bougeGlisse(zoneBarre, mouse.x, mouse.y);
                }
                onReleased: m.racine.finGlisse()
                onCanceled: m.racine.annulerGlisse()
            }
        }
        // Au clavier : rappel des touches
        Rectangle {
            visible: m.auClavier
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10
            z: 2
            height: 22
            width: Math.min(aideClavier.implicitWidth + 18, parent.width - 50)
            radius: 6
            color: Theme.accent
            Text {
                id: aideClavier
                anchors.centerIn: parent
                width: parent.width - 12
                horizontalAlignment: Text.AlignHCenter
                text: m.tenu ? Langue.t("←↑↓→ déplacer · Maj+←/→ largeur · + − hauteur · Entrée poser")
                             : Langue.t("Entrée prendre · + − hauteur · Suppr tiroir · Échap terminer")
                color: Theme.surAccent
                font.family: Theme.policeMono
                font.pixelSize: 10
                elide: Text.ElideRight
            }
        }
        // Variante actuelle, en clair : au survol et pendant qu'on change la taille
        Rectangle {
            visible: !m.auClavier && (zoneGlisse.containsMouse || zoneTaille.containsMouse || m.racine.redim === m.cle) && parent.height > 70
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10
            height: 20
            width: Math.min(aide.implicitWidth + 16, parent.width - 60)
            radius: 6
            color: Qt.rgba(0, 0, 0, 0.55)
            Text {
                id: aide
                anchors.centerIn: parent
                width: parent.width - 12
                horizontalAlignment: Text.AlignHCenter
                text: Langue.t(m.infos.variantes[m.cran])
                color: "#ffffff"
                font.family: Theme.policeMono
                font.pixelSize: 10
                elide: Text.ElideRight
            }
        }

        // ✕ : ranger dans le tiroir
        Rectangle {
            visible: !m.infos.fixe
            anchors.right: parent.right
            anchors.rightMargin: 8
            y: -9
            width: 20
            height: 20
            radius: 10
            color: zoneRetirer.containsMouse ? Theme.zoneRouge : Theme.toucheSombre
            Text {
                anchors.centerIn: parent
                text: "✕"
                color: "#f2f0ea"
                font.pixelSize: 10
                font.weight: Font.Bold
            }
            MouseArea {
                id: zoneRetirer
                anchors.fill: parent
                anchors.margins: -12        // 44 px au doigt (écran tactile)
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: m.racine.retirerModule(m.cle)
            }
        }

        // Poignée du coin : taille par crans
        Item {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: 26
            height: 26
            // Poignée de la maquette : deux traits en biais dans le coin
            Shape {
                id: coin
                x: parent.width - 16
                y: parent.height - 16
                width: 12
                height: 12
                preferredRendererType: Shape.CurveRenderer
                readonly property color teinte: zoneTaille.pressed || zoneTaille.containsMouse || m.racine.redim === m.cle ? Theme.accent : (Theme.retro ? "#8a857c" : Theme.discret)
                ShapePath {
                    strokeColor: coin.teinte
                    strokeWidth: 1.6
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathMove { x: 11; y: 3 }
                    PathLine { x: 3; y: 11 }
                    PathMove { x: 11; y: 7 }
                    PathLine { x: 7; y: 11 }
                }
            }
            MouseArea {
                id: zoneTaille
                anchors.fill: parent
                anchors.margins: -9         // 44 px au doigt
                hoverEnabled: true
                preventStealing: true
                cursorShape: Qt.SizeFDiagCursor
                property point depart
                property int h0: 1
                property int l0: 1
                onPressed: mouse => {
                    depart = mapToItem(null, mouse.x, mouse.y);
                    h0 = m.cran;
                    l0 = m.part;
                    m.racine.redim = m.cle;
                }
                onPositionChanged: mouse => {
                    if (!pressed)
                        return;
                    const p = mapToItem(null, mouse.x, mouse.y);
                    const h = Math.max(0, Math.min(2, h0 + Math.round((p.y - depart.y) / 28)));
                    const l = m.partage ? Math.max(1, Math.min(3, l0 + Math.round((p.x - depart.x) / 70))) : l0;
                    if (h !== m.cran || l !== m.part)
                        m.racine.changerTaille(m.cle, h, l, false);
                }
                onReleased: {
                    m.racine.redim = "";
                    m.racine.changerTaille(m.cle, m.cran, m.part, true);
                }
            }
        }
    }
}
