// Géré par Foyer. Calculatrice (thème Atelier) : afficheur jaune, touches.
// Au clavier : chiffres, + - * /, Entrée (=), Échap (retour), Suppr (effacer),
// Retour arrière. Le résultat se copie d'un clic sur l'afficheur.
import QtQuick
import QtQuick.Layouts
import Quickshell

Item {
    id: calc
    property bool actif: false
    signal fermer
    implicitHeight: colonne.implicitHeight

    property string ecran: "0"
    property string haut: ""
    property var acc: null
    property string op: ""
    property bool neuf: true

    function ouvrir() {
        forceActiveFocus();
    }
    function nombre() {
        return parseFloat(ecran.replace(",", "."));
    }
    function format(x) {
        if (!isFinite(x))
            return Langue.t("ERREUR");
        const r = Math.round(x * 1e10) / 1e10;
        let t = String(r);
        if (t.length > 14)
            t = r.toPrecision(10).replace(/\.?0+e/, "e");
        return t.replace(".", ",");
    }
    function appliquer() {
        const v = nombre();
        if (op === "" || acc === null)
            return v;
        return op === "+" ? acc + v : op === "−" ? acc - v : op === "×" ? acc * v : acc / v;
    }
    function touche(t) {
        if (/^[0-9]$/.test(t)) {
            ecran = neuf || ecran === "0" ? t : (ecran + t).slice(0, 14);
            neuf = false;
        } else if (t === "00") {
            touche("0");
            touche("0");
        } else if (t === ",") {
            if (neuf) {
                ecran = "0,";
                neuf = false;
            } else if (!ecran.includes(","))
                ecran += ",";
        } else if (t === "C") {
            ecran = "0"; haut = ""; acc = null; op = ""; neuf = true;
        } else if (t === "⌫") {
            ecran = ecran.length > 1 && !neuf ? ecran.slice(0, -1) : "0";
        } else if (t === "±") {
            ecran = ecran.startsWith("-") ? ecran.slice(1) : (ecran === "0" ? "0" : "-" + ecran);
        } else if (t === "%") {
            ecran = format(nombre() / 100);
        } else if (t === "=") {
            const r = appliquer();
            haut = acc !== null && op ? format(acc) + " " + op + " " + format(nombre()) + " =" : "";
            ecran = format(r); acc = null; op = ""; neuf = true;
        } else {
            const r = neuf && op ? acc : appliquer();
            acc = r; op = t; ecran = format(r); haut = format(r) + " " + t; neuf = true;
        }
    }

    Keys.onPressed: event => {
        const k = event.text;
        if (event.key === Qt.Key_Escape) calc.fermer();
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || k === "=") touche("=");
        else if (event.key === Qt.Key_Backspace) touche("⌫");
        else if (event.key === Qt.Key_Delete) touche("C");
        else if (/^[0-9]$/.test(k)) touche(k);
        else if (k === "," || k === ".") touche(",");
        else if (k === "+") touche("+");
        else if (k === "-") touche("−");
        else if (k === "*" || k === "x") touche("×");
        else if (k === "/") touche("÷");
        else if (k === "%") touche("%");
        else return;
        event.accepted = true;
    }

    ColumnLayout {
        id: colonne
        width: parent.width
        spacing: 14

        EnteteVue {
            Layout.fillWidth: true
            titre: Langue.t("CALCULATRICE")
            detail: Langue.t("CLAVIER ACTIF")
            onRetour: calc.fermer()
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 96
            radius: 10
            color: Theme.afficheur
            border.width: 1
            border.color: Qt.darker(Theme.afficheur, 1.25)
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 0
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    text: calc.haut
                    color: Theme.encreAfficheur
                    font.family: Theme.policeAfficheur
                    font.pixelSize: 20
                }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    text: calc.ecran
                    color: Theme.encreAfficheur
                    font.family: Theme.policeAfficheur
                    font.pixelSize: 56
                    elide: Text.ElideLeft
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Quickshell.execDetached(["wl-copy", calc.ecran.replace(",", ".")])
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 5
            columnSpacing: 10
            rowSpacing: 10
            Repeater {
                model: ["C", "⌫", "±", "%", "÷", "7", "8", "9", "x²", "×", "4", "5", "6", "1/x", "−", "1", "2", "3", "00", "+", "0", ",", "π", "√", "="]
                delegate: Touche {
                    required property string modelData
                    readonly property bool operation: "÷×−+".includes(modelData)
                    readonly property bool fonction: ["C", "⌫", "±", "%", "x²", "1/x", "π", "√"].includes(modelData)
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: 50
                    arrondi: 10
                    texte: modelData
                    tailleTexte: 17
                    sombre: operation || fonction
                    accent: modelData === "="
                    onClic: {
                        if (modelData === "π") {
                            calc.ecran = calc.format(Math.PI);
                            calc.neuf = true;
                        } else if (modelData === "x²") {
                            calc.ecran = calc.format(Math.pow(calc.nombre(), 2));
                            calc.neuf = true;
                        } else if (modelData === "1/x") {
                            calc.ecran = calc.format(1 / calc.nombre());
                            calc.neuf = true;
                        } else if (modelData === "√") {
                            calc.ecran = calc.format(Math.sqrt(calc.nombre()));
                            calc.neuf = true;
                        } else
                            calc.touche(modelData);
                        calc.forceActiveFocus();
                    }
                }
            }
        }
        Text {
            Layout.fillWidth: true
            text: Langue.t("Astuce : on peut aussi taper un calcul directement dans la recherche du hub. Clic sur l'afficheur : résultat copié.")
            color: Theme.discret
            font.family: Theme.police
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }
    }
}
