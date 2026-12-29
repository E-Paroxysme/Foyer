// Géré par Foyer. Plaquette noire à volet, comme les vieux réveils : quand la
// valeur change, le volet du haut tombe et découvre la nouvelle.
//   Volet { valeur: "09"; width: 120; height: 130 }
// Le basculement est un écrasement vertical autour de la charnière (pas de 3D) :
// même dessin, et rien à calculer entre deux changements.
import QtQuick

Item {
    id: volet
    property string valeur: ""
    property string ancienne: valeur
    property string nouvelle: valeur
    property real phase: 1                  // 0 : ancienne valeur ; 1 : nouvelle
    readonly property real fente: Math.max(1.5, height * 0.014)
    readonly property real corps: Math.max(10, Math.min(volet.height * 0.82, volet.width * 0.7))
    readonly property real rayon: Math.min(12, height * 0.09)

    onValeurChanged: {
        ancienne = nouvelle;
        nouvelle = valeur;
        // Première valeur, ou animations coupées : pas de volet
        if (ancienne === "" || ancienne === nouvelle || Theme.duree === 0) {
            chute.stop();
            phase = 1;
        } else {
            chute.restart();
        }
    }
    NumberAnimation {
        id: chute
        target: volet
        property: "phase"
        from: 0
        to: 1
        duration: 520
        easing.type: Easing.InQuad          // il tombe : de plus en plus vite
    }

    // Une moitié de plaquette
    component Moitie: Item {
        id: m
        property string texte
        property bool haut: true
        property real ombre: 0
        width: volet.width
        height: (volet.height - volet.fente) / 2
        clip: true
        Rectangle {
            y: m.haut ? 0 : -(volet.height + volet.fente) / 2
            width: volet.width
            height: volet.height
            radius: volet.rayon
            color: m.haut ? Theme.toucheSombreHaut : Theme.toucheSombreBas
            border.width: 1
            border.color: Theme.toucheSombreBord
            Text {
                anchors.centerIn: parent
                text: m.texte
                color: Theme.surSombre
                font.family: Theme.police
                font.pixelSize: volet.corps
                font.weight: Font.DemiBold
                font.letterSpacing: -volet.corps * 0.03
                font.features: ({ "tnum": 1 })
            }
        }
        Rectangle { anchors.fill: parent; radius: volet.rayon; color: Theme.toucheSombreOmbre; opacity: m.ombre }
    }

    // Le fond de la fente
    Rectangle { anchors.fill: parent; anchors.topMargin: parent.height * 0.3; anchors.bottomMargin: anchors.topMargin; anchors.leftMargin: 1; anchors.rightMargin: 1; color: Theme.toucheSombreOmbre }
    Moitie { texte: volet.nouvelle }
    Moitie { y: volet.height - height; haut: false; texte: volet.phase < 1 ? volet.ancienne : volet.nouvelle; ombre: volet.phase > 0.5 && volet.phase < 1 ? (volet.phase - 0.5) * 0.7 : 0 }
    // Le volet : d'abord le haut de l'ancienne, puis le bas de la nouvelle
    Moitie {
        visible: volet.phase < 0.5
        texte: volet.ancienne
        ombre: volet.phase * 0.9
        transform: Scale { origin.y: volet.height / 2; yScale: Math.max(0.001, Math.cos(volet.phase * Math.PI)) }
    }
    Moitie {
        visible: volet.phase >= 0.5 && volet.phase < 1
        y: volet.height - height
        haut: false
        texte: volet.nouvelle
        ombre: (1 - volet.phase) * 0.9
        transform: Scale { origin.y: -volet.fente / 2; yScale: Math.max(0.001, -Math.cos(volet.phase * Math.PI)) }
    }
    // Charnières
    Repeater {
        model: 2
        delegate: Rectangle {
            required property int index
            width: Math.max(3, volet.width * 0.035)
            height: Math.max(8, volet.height * 0.13)
            radius: width / 3
            x: index === 0 ? 0 : volet.width - width
            y: (volet.height - height) / 2
            color: Theme.ledEteinte
            border.width: 1
            border.color: Theme.toucheSombreBord
        }
    }
}
