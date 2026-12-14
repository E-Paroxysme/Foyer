// Géré par Foyer. Météo (thème Atelier) : icône en gros pixels, température,
// prévisions sur 5 jours. Données Open-Meteo (sans compte, sans traçage) pour
// la ville choisie ici ; relues toutes les 30 minutes au plus.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: meteo
    property bool actif: false
    property var donnees: null
    signal fermer
    signal actualiser
    implicitHeight: colonne.implicitHeight
    readonly property string outil: Quickshell.env("HOME") + "/.local/share/foyer/bin/foyer-reglages"
    readonly property bool aConfigurer: !donnees || !donnees.actuel

    function ouvrir() {
        champ.text = "";
        if (aConfigurer)
            champ.forceActiveFocus();
        else
            forceActiveFocus();
    }
    Keys.onEscapePressed: meteo.fermer()

    Process {
        id: changerLieu
        property string message: ""
        stderr: StdioCollector { id: erreurLieu }
        onExited: code => {
            changerLieu.message = code === 0 ? "" : (erreurLieu.text.trim() || Langue.t("Ville introuvable."));
            if (code === 0)
                meteo.actualiser();
        }
    }

    // Catégorie de temps à partir du code WMO
    function genre(code) {
        if (code === undefined || code === null) return "nuage";
        if (code <= 1) return "soleil";
        if (code === 2) return "voile";
        if (code === 3 || code === 45 || code === 48) return "nuage";
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "neige";
        if (code >= 95) return "orage";
        return "pluie";
    }
    function libelle(code) {
        return ({ soleil: Langue.t("ENSOLEILLÉ"), voile: Langue.t("ÉCLAIRCIES"), nuage: Langue.t("COUVERT"), pluie: Langue.t("PLUIE"), neige: Langue.t("NEIGE"), orage: Langue.t("ORAGE") })[genre(code)];
    }
    // Dessins 10×10 : S soleil, O soleil foncé, N nuage, B goutte, W neige, E éclair
    readonly property var dessins: ({
        soleil: ["....S.....", ".S..S..S..", "..SSSSS...", "..SOOOS...", "SSSOOOSSS.", "..SOOOS...", "..SSSSS...", ".S..S..S..", "....S.....", ".........."],
        voile: ["...S......", ".S.S.S....", "..SSS.....", "SSSOS.....", "..SSNNN...", ".SNNNNNN..", "..NNNNNNNN", "..NNNNNNNN", "...NNNNNN.", ".........."],
        nuage: ["..........", "...NNN....", "..NNNNN...", ".NNNNNNNN.", "NNNNNNNNNN", "NNNNNNNNNN", "NNNNNNNNNN", ".NNNNNNNN.", "..........", ".........."],
        pluie: ["...NNN....", "..NNNNN...", ".NNNNNNNN.", "NNNNNNNNNN", "NNNNNNNNNN", ".NNNNNNNN.", "..........", ".B..B..B..", "B..B..B...", ".........."],
        neige: ["...NNN....", "..NNNNN...", ".NNNNNNNN.", "NNNNNNNNNN", "NNNNNNNNNN", ".NNNNNNNN.", "..........", ".W...W..W.", "...W...W..", ".W...W...."],
        orage: ["...NNN....", "..NNNNN...", ".NNNNNNNN.", "NNNNNNNNNN", "NNNNNNNNNN", ".NNNNNNNN.", "....EE....", "...EE.....", "....EE....", "...E......"]
    })
    function pixels(code) {
        const couleurs = { S: "#f2b705", O: "#e0a400", N: "#7d776c", B: "#2f6fdb", W: "#ffffff", E: "#f2b705" };
        return [].concat(...dessins[genre(code)].map(l => l.split("").map(c => couleurs[c] || "transparent")));
    }

    ColumnLayout {
        id: colonne
        width: parent.width
        spacing: 14

        EnteteVue {
            Layout.fillWidth: true
            titre: Langue.t("MÉTÉO")
            detail: meteo.donnees && meteo.donnees.lieu ? meteo.donnees.lieu.toUpperCase() : ""
            onRetour: meteo.fermer()
        }

        // Aujourd'hui
        Rectangle {
            visible: !meteo.aConfigurer
            Layout.fillWidth: true
            implicitHeight: 150
            radius: 12
            border.width: 1
            border.color: Qt.darker(Theme.cadranBas, 1.12)
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.cadran }
                GradientStop { position: 1; color: Theme.cadranBas }
            }
            RowLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 26
                Grid {
                    columns: 10
                    spacing: 1
                    Repeater {
                        model: meteo.donnees ? meteo.pixels(meteo.donnees.actuel.code) : []
                        delegate: Rectangle {
                            required property var modelData
                            width: 9
                            height: 9
                            color: modelData
                        }
                    }
                }
                ColumnLayout {
                    spacing: 4
                    Text {
                        text: meteo.donnees ? Math.round(meteo.donnees.actuel.temperature) + "°" : ""
                        color: Theme.encre
                        font.family: Theme.policeMono
                        font.pixelSize: 64
                        font.weight: Font.Medium
                        font.letterSpacing: -3
                    }
                    Text {
                        text: meteo.donnees ? meteo.libelle(meteo.donnees.actuel.code) + Langue.t(" · RESSENTI ") + Math.round(meteo.donnees.actuel.ressenti) + "°" : ""
                        color: Theme.etiquetteCadran
                        font.family: Theme.policeMono
                        font.pixelSize: 11
                        font.letterSpacing: 1.5
                    }
                }
                Item { Layout.fillWidth: true }
                ColumnLayout {
                    spacing: 6
                    Repeater {
                        model: meteo.donnees ? [[Langue.t("VENT"), Math.round(meteo.donnees.actuel.vent) + " km/h"], [Langue.t("MAX"), Math.round(meteo.donnees.jours[0].max) + "°"], [Langue.t("MIN"), Math.round(meteo.donnees.jours[0].min) + "°"]] : []
                        delegate: RowLayout {
                            required property var modelData
                            spacing: 10
                            Text { text: modelData[0]; color: Theme.etiquetteCadran; font.family: Theme.policeMono; font.pixelSize: 10; font.letterSpacing: 1.5; Layout.preferredWidth: 40 }
                            Text { text: modelData[1]; color: Theme.encre; font.family: Theme.policeMono; font.pixelSize: 13; font.weight: Font.DemiBold }
                        }
                    }
                }
            }
        }

        // Prochains jours
        RowLayout {
            visible: !meteo.aConfigurer
            Layout.fillWidth: true
            spacing: 10
            Repeater {
                model: meteo.donnees ? meteo.donnees.jours.slice(1, 5) : []
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 112
                    radius: 12
                    color: Theme.module
                    border.width: 1
                    border.color: Theme.moduleBord
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: new Date(parent.parent.modelData.date + "T12:00:00").toLocaleDateString(Qt.locale(Langue.locale), "ddd").replace(".", "").toUpperCase()
                            color: Theme.etiquette
                            font.family: Theme.policeMono
                            font.pixelSize: 10
                            font.letterSpacing: 1.5
                        }
                        Grid {
                            Layout.alignment: Qt.AlignHCenter
                            columns: 10
                            spacing: 0
                            Repeater {
                                model: meteo.pixels(parent.parent.parent.modelData.code)
                                delegate: Rectangle {
                                    required property var modelData
                                    width: 4
                                    height: 4
                                    color: modelData
                                }
                            }
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Math.round(parent.parent.modelData.max) + "° / " + Math.round(parent.parent.modelData.min) + "°"
                            color: Theme.encre
                            font.family: Theme.policeMono
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }

        // Choix de la ville
        Text {
            visible: meteo.aConfigurer
            Layout.fillWidth: true
            text: Langue.t("Indique ta ville pour afficher la météo (données Open-Meteo, sans compte).")
            color: Theme.texte
            font.family: Theme.police
            font.pixelSize: 14
            wrapMode: Text.WordWrap
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            TextField {
                id: champ
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                placeholderText: meteo.aConfigurer ? Langue.t("VILLE (EX. LYON)") : Langue.t("CHANGER DE VILLE")
                placeholderTextColor: Theme.discret
                color: Theme.texte
                font.family: Theme.policeMono
                font.pixelSize: 13
                leftPadding: 14
                background: Rectangle {
                    radius: 10
                    color: Theme.creux
                    border.width: champ.activeFocus ? 2 : 1
                    border.color: champ.activeFocus ? Theme.accent : Qt.darker(Theme.creux, 1.08)
                }
                Keys.onEscapePressed: meteo.fermer()
                onAccepted: boutonLieu.clic()
            }
            Touche {
                id: boutonLieu
                implicitHeight: 42
                texte: Langue.t("VALIDER")
                actif: champ.text.trim().length > 1
                onClic: {
                    changerLieu.running = false;
                    changerLieu.command = [meteo.outil, "meteo-lieu", champ.text.trim()];
                    changerLieu.running = true;
                }
            }
        }
        Text {
            visible: changerLieu.message !== ""
            text: changerLieu.message
            color: Theme.alerte
            font.family: Theme.police
            font.pixelSize: 12
        }
    }
}
