// Géré par Foyer. Module « Réglages rapides » du hub : Wi-Fi, Bluetooth, ne pas
// déranger, mode avion, rester éveillé, en un clic (comme le menu rapide des
// autres bureaux). Wi-Fi et Bluetooth : un clic ouvre leur bulle (BulleRapide).
// Clic droit sur une touche : la rubrique des réglages.
// Petit : icônes seules ; normal : icône et nom ; grand : icône, nom et état
// (réseau connecté, appareils Bluetooth).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

CadreModule {
    id: mod
    required property var hub
    property int cran: 1
    property bool actif: false
    // { wifi: { actif, reseau }, bt: { actif, appareils }, avion }
    property var etat: ({ wifi: { actif: false, reseau: "" }, bt: { actif: false, appareils: 0 }, avion: false })
    readonly property string outil: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-reglages"

    titre: cran === 0 ? "" : Langue.t("RÉGLAGES RAPIDES")
    marge: cran === 0 ? 10 : 14

    readonly property var p: hub.pastille
    readonly property var interrupteurs: [
        { id: "wifi", nom: Langue.t("Wi-Fi"), rubrique: "wifi", allume: !!etat.wifi.actif,
          etat: etat.wifi.actif ? (etat.wifi.reseau || Langue.t("Pas connecté")) : Langue.t("Coupé"),
          trace: "M2 9a15 15 0 0 1 20 0M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M12 19.5h.01" },
        { id: "bt", nom: Langue.t("Bluetooth"), rubrique: "bluetooth", allume: !!etat.bt.actif,
          etat: !etat.bt.actif ? Langue.t("Coupé") : (etat.bt.appareils > 0 ? etat.bt.appareils + (etat.bt.appareils > 1 ? Langue.t(" connectés") : Langue.t(" connecté")) : Langue.t("Aucun appareil")),
          trace: "M7 7l10 10-5 5V2l5 5L7 17" },
        { id: "ndd", nom: Langue.t("Ne pas déranger"), rubrique: "notifications", allume: !!(p && p.nePasDeranger),
          etat: p && p.nePasDeranger ? Langue.t("Notifications muettes") : Langue.t("Non"),
          trace: "M20 14.5A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5z" },
        { id: "avion", nom: Langue.t("Mode avion"), rubrique: "wifi", allume: !!etat.avion,
          etat: etat.avion ? Langue.t("Radios coupées") : Langue.t("Non"),
          trace: "M21 16v-2l-8-5V3.5a1.5 1.5 0 0 0-3 0V9l-8 5v2l8-2.5V19l-2 1.5V22l3.5-1 3.5 1v-1.5L13 19v-5.5z" },
        { id: "eveille", nom: Langue.t("Rester éveillé"), rubrique: "energie", allume: !!(p && p.eveille),
          etat: p && p.eveille ? Langue.t("Veille bloquée") : Langue.t("Non"),
          trace: "M4 9h13v5a5 5 0 0 1-5 5H9a5 5 0 0 1-5-5zM17 10h2a2 2 0 0 1 0 4h-2M8 3v3M12 3v3" }
    ]

    function lire() {
        lecture.lancer();
    }
    // Clic : Wi-Fi et Bluetooth ouvrent leur bulle (interrupteur + choix du réseau
    // ou de l'appareil) ; les autres basculent directement.
    function cliquer(i, source) {
        if (i.id === "wifi" || i.id === "bt")
            hub.ouvrirBulle(i.id, source, etat, mod);
        else
            basculer(i);
    }
    function basculer(i) {
        const v = !i.allume;
        // Effet immédiat à l'écran, puis relecture de l'état réel
        const e = JSON.parse(JSON.stringify(etat));
        let args = [];
        if (i.id === "wifi") { e.wifi.actif = v; args = ["wifi", v ? "on" : "off"]; }
        else if (i.id === "bt") { e.bt.actif = v; args = ["bt", v ? "on" : "off"]; }
        else if (i.id === "avion") { e.avion = v; args = ["avion", v ? "1" : "0"]; }
        else if (i.id === "ndd") { if (p) p.nePasDeranger = v; return; }
        else if (i.id === "eveille") { if (p) p.eveille = v; return; }
        etat = e;
        action.lancer(args);
    }

    // État léger relu toutes les 10 s, seulement quand le module est visible
    Commande {
        id: lecture
        nom: "réglages rapides"
        commande: [mod.outil, "rapides"]
        actif: mod.actif
        auDemarrage: true
        intervalle: 10000
        delai: 8000
        onResultat: d => mod.etat = d
    }
    Commande {
        id: action
        nom: "réglages rapides (action)"
        format: "texte"
        commande: [mod.outil]
        onFinie: mod.lire()
    }

    // Rangées centrées dans la carte, la dernière aussi
    GrilleCentree {
        id: grilleRapides
        Layout.fillWidth: true
        // Petit : autant d'icônes que la largeur permet ; sinon 2 par ligne (3 si large)
        colonnes: mod.cran === 0 ? Math.max(1, Math.min(mod.interrupteurs.length, Math.floor((width + 8) / 48))) : (width >= 520 ? 3 : 2)
        nombre: mod.interrupteurs.length
        largeurCase: mod.cran === 0 ? 40 : 0
        espaceH: 8
        espaceV: 8
        Repeater {
            model: mod.interrupteurs
            delegate: Item {
                id: inter
                required property var modelData
                required property int index
                x: grilleRapides.xDe(index)
                y: grilleRapides.yDe(index)
                width: grilleRapides.case_
                height: mod.cran === 0 ? 40 : (mod.cran === 2 ? 58 : 44)
                implicitHeight: height
                // Petite taille : l'icône seule ne se devine pas toujours (le café de
                // « rester éveillé ») ; son nom et son état au survol
                readonly property string description: inter.modelData.nom + " · " + inter.modelData.etat
                Accessible.role: Accessible.Button
                Accessible.name: description
                HoverHandler { id: survolInter }
                InfoBulle {
                    visible: mod.cran === 0 && survolInter.hovered
                    text: inter.description
                }

                // Atelier : touche à LED (allumée = actif)
                Touche {
                    visible: Theme.retro
                    anchors.fill: parent
                    arrondi: 10
                    led: mod.cran > 0
                    allumee: inter.modelData.allume
                    accent: mod.cran === 0 && inter.modelData.allume
                    trace: inter.modelData.trace
                    tailleIcone: mod.cran === 0 ? 17 : 16
                    tailleTexte: 10
                    texte: mod.cran === 0 ? "" : inter.modelData.nom.toUpperCase()
                    onClic: mod.cliquer(inter.modelData, inter)
                    onClicDroit: mod.hub.ouvrirReglages(inter.modelData.rubrique)
                }
                Text {
                    visible: Theme.retro && mod.cran === 2
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 7
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 16
                    horizontalAlignment: Text.AlignHCenter
                    text: inter.modelData.etat.toUpperCase()
                    color: Theme.paleModule
                    font.family: Theme.policeMono
                    font.pixelSize: 9
                    font.letterSpacing: 0.5
                    elide: Text.ElideRight
                }

                // Autres thèmes : pastille pleine (accent) quand c'est actif
                Rectangle {
                    visible: !Theme.retro
                    anchors.fill: parent
                    radius: mod.cran === 0 ? width / 2 : Theme.arrondiLigne
                    color: inter.modelData.allume ? Theme.accent : (zoneInter.containsMouse ? Theme.carteChoisie : Theme.carte)
                    border.width: inter.modelData.allume ? 0 : 1
                    border.color: Theme.trait
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: mod.cran === 0 ? 0 : 12
                        anchors.rightMargin: mod.cran === 0 ? 0 : 10
                        spacing: 10
                        Icone {
                            Layout.alignment: mod.cran === 0 ? Qt.AlignHCenter : Qt.AlignVCenter
                            Layout.fillWidth: mod.cran === 0
                            trace: inter.modelData.trace
                            taille: 17
                            couleur: inter.modelData.allume ? Theme.surAccent : Theme.texte
                        }
                        ColumnLayout {
                            visible: mod.cran > 0
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                text: inter.modelData.nom
                                color: inter.modelData.allume ? Theme.surAccent : Theme.texte
                                font.family: Theme.police
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Text {
                                visible: mod.cran === 2
                                Layout.fillWidth: true
                                text: inter.modelData.etat
                                color: inter.modelData.allume ? Theme.surAccent : Theme.discret
                                opacity: inter.modelData.allume ? 0.85 : 1
                                font.family: Theme.police
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                    }
                    MouseArea {
                        id: zoneInter
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: m => m.button === Qt.RightButton ? mod.hub.ouvrirReglages(inter.modelData.rubrique) : mod.cliquer(inter.modelData, inter)
                    }
                }
            }
        }
    }
}
