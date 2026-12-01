// Géré par Foyer. Vue du hub créée à sa première ouverture, puis gardée : le hub
// démarre sans construire Réglages, Applications, Logithèque… tant qu'on ne les
// ouvre pas (moins de mémoire, moins de liaisons recalculées en arrière-plan).
//   VueDifferee { id: chargeX; racine: hub; nom: "x"; sourceComponent: X { … } }
// La création est synchrone : dès que racine.vue vaut « nom », l'objet existe,
// donc « vue = "x"; vueX.ouvrir() » fonctionne dans cet ordre.
import QtQuick

Loader {
    id: differee
    property var racine
    property string nom
    // Vue visible quand racine.vue vaut nom (le calendrier utilise aussi « actif »)
    readonly property bool montree: racine ? racine.vue === nom : false
    property bool voulue: false
    active: voulue
    onMontreeChanged: if (montree) voulue = true
    Component.onCompleted: if (montree) voulue = true

    opacity: montree ? 1 : 0
    visible: opacity > 0
    Behavior on opacity {
        NumberAnimation { duration: Theme.duree }
    }
}
