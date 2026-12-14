// Géré par Foyer. Vumètre à aiguille (thème Atelier) : cadran crème, échelle
// 0–100, zone rouge au-delà de 80, aiguille amortie qui glisse entre les mesures.
//   Vumetre { nom: "CPU"; valeur: 42; detail: "52 °C" }
import QtQuick
import QtQuick.Shapes

Item {
    id: vu
    property string nom: "CPU"
    property real valeur: 0                // 0 à 100
    property string detail: ""
    // Hauteur du cadran : 56 mini (sans graduations ni chiffres), 104 normal, 140 grand
    property real hauteurCadran: 104
    readonly property bool mini: hauteurCadran < 80
    readonly property real pivotX: cadran.width / 2
    readonly property real pivotY: cadran.height + 6
    readonly property real rayon: Math.min(cadran.width / 2 - 6, cadran.height - 4)

    implicitWidth: 220
    implicitHeight: cadran.height + (mini ? 20 : 30)

    Rectangle {
        id: cadran
        width: parent.width
        height: vu.hauteurCadran
        radius: 10
        clip: true
        border.width: 1
        border.color: Qt.darker(Theme.cadranBas, 1.12)
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.cadran }
            GradientStop { position: 1; color: Theme.cadranBas }
        }

        // Zone rouge (80 → 100)
        Shape {
            anchors.fill: parent
            preferredRendererType: Theme.eco ? Shape.GeometryRenderer : Shape.CurveRenderer
            ShapePath {
                fillColor: "transparent"
                strokeColor: Theme.alerte
                strokeWidth: 5
                PathAngleArc {
                    centerX: vu.pivotX
                    centerY: vu.pivotY
                    radiusX: vu.rayon + 2
                    radiusY: vu.rayon + 2
                    startAngle: -90 + 30
                    sweepAngle: 20
                }
            }
        }

        // Graduations : tous les 5, longues tous les 20
        Repeater {
            model: 21
            delegate: Rectangle {
                id: grad
                required property int index
                readonly property bool longue: index % 4 === 0
                x: vu.pivotX - width / 2
                y: vu.pivotY - vu.rayon
                width: longue ? (vu.mini ? 1.3 : 1.6) : 1
                height: longue ? (vu.mini ? 7 : 12) : (vu.mini ? 4 : 7)
                color: index >= 16 ? Theme.alerte : Theme.encreCadran
                transform: Rotation {
                    origin.x: grad.width / 2
                    origin.y: vu.rayon
                    angle: -50 + grad.index * 5
                }
            }
        }
        Repeater {
            model: vu.mini ? [0, 50, 100] : [0, 20, 40, 60, 80, 100]
            delegate: Text {
                required property var modelData
                readonly property real a: (-50 + modelData) * Math.PI / 180
                readonly property real r: vu.rayon - (vu.mini ? 14 : 22)
                x: vu.pivotX + r * Math.sin(a) - width / 2
                y: vu.pivotY - r * Math.cos(a) - height / 2
                text: modelData
                color: modelData >= 80 ? Theme.alerte : Theme.encreCadran
                font.family: Theme.policeMono
                font.pixelSize: vu.mini ? 7 : 8
            }
        }
        // Nom (CPU, GPU) en bas à gauche : l'aiguille ne passe jamais là (elle
        // part d'un pivot au milieu du bas). Au centre, elle le barrait.
        Text {
            x: vu.mini ? 8 : 12
            y: parent.height - height - (vu.mini ? 4 : 7)
            text: vu.nom
            color: Theme.encreCadran
            font.family: Theme.policeMono
            font.pixelSize: vu.mini ? 8 : 10
            font.weight: Font.DemiBold
            font.letterSpacing: 2
        }

        // Aiguille
        Rectangle {
            id: aiguille
            x: vu.pivotX - width / 2
            y: vu.pivotY - vu.rayon - 4
            width: 1.6
            height: vu.rayon + 4
            antialiasing: true
            color: Theme.encre
            transform: Rotation {
                origin.x: aiguille.width / 2
                origin.y: aiguille.height
                angle: -50 + Math.max(0, Math.min(100, vu.valeur))
                Behavior on angle {
                    enabled: Theme.animations && !Theme.eco
                    // Les mesures arrivent 4 fois par seconde, déjà lissées : un ressort
                    // presque amorti suit sans à-coup et garde sa vitesse d'une mesure
                    // à l'autre (un rebond léger seulement sur un grand saut).
                    SpringAnimation { spring: 3.2; damping: 0.42; mass: 1.1; epsilon: 0.05 }
                }
            }
        }
        Rectangle {
            x: vu.pivotX - 11
            y: vu.pivotY - 11
            width: 22
            height: 22
            radius: 11
            color: Theme.toucheSombre
        }
        // Vis du cadran
        Rectangle { x: 6; y: 6; width: 5; height: 5; radius: 2.5; color: Qt.darker(Theme.cadranBas, 1.18) }
        Rectangle { x: parent.width - 11; y: 6; width: 5; height: 5; radius: 2.5; color: Qt.darker(Theme.cadranBas, 1.18) }
    }

    Row {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        Text {
            width: parent.width / 2
            text: Math.round(vu.valeur) + " %"
            color: Theme.encre
            font.family: Theme.policeMono
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width / 2
            horizontalAlignment: Text.AlignRight
            text: vu.detail
            color: Theme.etiquette
            font.family: Theme.policeMono
            font.pixelSize: 11
        }
    }
}
