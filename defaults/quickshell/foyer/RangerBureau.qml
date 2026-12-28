// Géré par Foyer. « Ranger le bureau » : la grille, comme sur un téléphone.
//   glisser un bibelot : le déplacer (place occupée : il revient d'où il vient)
//   tirer un bord ou le coin : changer sa taille, entre son mini et son maxi
//   barre du bas : ceux qui ne sont pas posés (clic : à la première place libre) ;
//   y glisser un bibelot, ou ✕, le retire
//   clavier : Tab, flèches (Maj : taille), Suppr, Entrée (terminé), Échap (annuler)
// Rien n'est enregistré avant « Terminé ».
import QtQuick
import Quickshell
import Quickshell.Wayland
import "Bibelots.js" as B

PanelWindow {
    id: fen
    screen: Bureau.ecran
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "foyer-ranger"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var g: Bureau.grille
    property string choisi: ""
    property string message: ""
    // En main : { cle, l, h, neuf } ; mx, my : son coin, en pixels de la scène
    property var main: null
    property real mx: 0
    property real my: 0
    property real dx: 0
    property real dy: 0
    property bool surBarre: false
    readonly property var cible: !main ? null : { id: main.cle, l: main.l, h: main.h,
        x: Math.max(0, Math.min(g.col - main.l, Math.round((mx - g.x) / g.pas))), y: Math.max(0, Math.min(g.lig - main.h, Math.round((my - g.y) / g.pas))) }
    property int version: 0                 // change à chaque modification du rangement
    readonly property bool cibleLibre: { version; return cible !== null && B.libre(places(), cible, g); }

    ListModel { id: modele }
    readonly property var aPoser: { version; const p = places().map(q => q.id); return Bureau.tous.filter(i => p.indexOf(i) < 0); }

    Component.onCompleted: {
        Bureau.recharger();                 // bibelots perso modifiés depuis
        for (const p of Bureau.places)
            modele.append({ cle: p.id, cx: p.x, cy: p.y, cl: p.l, ch: p.h });
        version++;
        fond.forceActiveFocus();
    }
    function places() {
        const r = [];
        for (let i = 0; i < modele.count; i++) {
            const m = modele.get(i);
            r.push({ id: m.cle, x: m.cx, y: m.cy, l: m.cl, h: m.ch });
        }
        return r;
    }
    function rang(cle) {
        for (let i = 0; i < modele.count; i++)
            if (modele.get(i).cle === cle)
                return i;
        return -1;
    }
    function mettre(p) {
        const i = rang(p.id);
        if (i < 0)
            modele.append({ cle: p.id, cx: p.x, cy: p.y, cl: p.l, ch: p.h });
        else
            modele.set(i, { cx: p.x, cy: p.y, cl: p.l, ch: p.h });
        choisi = p.id;
        message = "";
        version++;
    }
    function retirer(cle) {
        const i = rang(cle);
        if (i >= 0)
            modele.remove(i);
        if (choisi === cle)
            choisi = "";
        message = "";
        version++;
    }
    function poser(cle) {
        const p = B.poser(places(), cle, Bureau.definitions[cle], g);
        if (p)
            mettre(p);
        else
            message = Langue.t("Plus de place : réduis ou retire un bibelot.");
    }
    function prendre(cle, l, h, px, py, ox, oy, neuf) {
        dx = ox;
        dy = oy;
        mx = px - ox;
        my = py - oy;
        main = { cle: cle, l: l, h: h, neuf: neuf };
        choisi = cle;
        message = "";
    }
    function suivre(px, py) {
        mx = px - dx;
        my = py - dy;
        surBarre = scene.mapToItem(fond, px, py).y > barre.y;
    }
    function lacher() {
        const c = cible, ok = cibleLibre, m = main, retire = surBarre;
        main = null;
        surBarre = false;
        if (retire) {
            if (!m.neuf)
                retirer(m.cle);
        } else if (ok)
            mettre(c);
        else
            message = Langue.t("Place occupée : il est revenu à sa place.");
    }
    function pousser(ex, ey, taille) {
        const p = places().find(q => q.id === choisi);
        if (!p)
            return;
        const q = Object.assign({}, p);
        if (taille) {
            const t = B.borner(p.l + ex, p.h + ey, Bureau.definitions[p.id], g);
            q.l = t[0];
            q.h = t[1];
        } else {
            q.x += ex;
            q.y += ey;
        }
        if (B.libre(places(), q, g))
            mettre(q);
    }
    function terminer() {
        Bureau.enregistrer(places());
        Bureau.ranger = false;
    }

    Rectangle {
        id: fond
        anchors.fill: parent
        readonly property color teinte: Theme.retro ? Theme.creux : Theme.panneau
        color: Qt.rgba(teinte.r, teinte.g, teinte.b, 0.96)
        focus: true
        Keys.onPressed: e => {
            const pas_ = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[e.key];
            if (e.key === Qt.Key_Escape)
                Bureau.ranger = false;
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
                fen.terminer();
            else if (e.key === Qt.Key_Delete && fen.choisi !== "")
                fen.retirer(fen.choisi);
            else if (e.key === Qt.Key_Tab && modele.count > 0)
                fen.choisi = modele.get((fen.rang(fen.choisi) + 1) % modele.count).cle;
            else if (pas_)
                fen.pousser(pas_[0], pas_[1], (e.modifiers & Qt.ShiftModifier) !== 0);
            else
                return;
            e.accepted = true;
        }
        MouseArea { anchors.fill: parent; onClicked: fen.choisi = "" }

        // --- En-tête ---
        Row {
            x: 28
            y: 16
            height: 36
            spacing: 10
            Rectangle { visible: Theme.retro; anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: 5; color: Theme.accent }
            Text { anchors.verticalCenter: parent.verticalCenter; text: Theme.retro ? Langue.t("Ranger le bureau").toUpperCase() : Langue.t("Ranger le bureau"); color: Theme.encreModule; font.family: Theme.police; font.pixelSize: Theme.retro ? 12 : 16; font.weight: Font.DemiBold; font.letterSpacing: Theme.retro ? 1.8 : 0 }
            Text { anchors.verticalCenter: parent.verticalCenter; leftPadding: 10; text: fen.message !== "" ? fen.message : Langue.t("Glisse pour déplacer, tire un bord pour agrandir"); color: fen.message !== "" ? Theme.alerte : Theme.paleModule; font.family: Theme.police; font.pixelSize: 13 }
        }
        Row {
            anchors { right: parent.right; rightMargin: 28 }
            y: 18
            spacing: 10
            Bouton { texte: Langue.t("Annuler"); onClic: Bureau.ranger = false }
            Bouton { objectName: "terminer"; texte: Langue.t("Terminé"); plein: true; implicitHeight: 32; onClic: fen.terminer() }
        }

        // --- La scène : tout le bureau, un peu réduit pour laisser voir la barre ---
        Item {
            id: scene
            objectName: "scene"
            width: fen.width
            height: fen.height
            x: (fen.width - width * scale) / 2
            y: 58
            transformOrigin: Item.TopLeft
            scale: Math.min(1, (fen.height - 58 - 84) / fen.height)

            Canvas {
                id: dessin
                x: fen.g.x
                y: fen.g.y
                width: fen.g.col * fen.g.pas
                height: fen.g.lig * fen.g.pas
                readonly property string trait: String(Theme.retro ? Theme.toucheBord : Theme.trait)
                onTraitChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d"), p = fen.g.pas, e = B.ECART / 2 * p / B.REFERENCE;
                    c.reset();
                    c.strokeStyle = trait;
                    c.lineWidth = 1;
                    c.beginPath();
                    for (let j = 0; j < fen.g.lig; j++)
                        for (let i = 0; i < fen.g.col; i++)
                            c.roundedRect(Math.round(i * p + e) + 0.5, Math.round(j * p + e) + 0.5, Math.round(p - 2 * e) - 1, Math.round(p - 2 * e) - 1, 8, 8);
                    c.stroke();
                }
            }
            // Où il va tomber
            Rectangle {
                visible: fen.main !== null && !fen.surBarre
                x: fen.g.x + (fen.cible ? fen.cible.x : 0) * fen.g.pas
                y: fen.g.y + (fen.cible ? fen.cible.y : 0) * fen.g.pas
                width: (fen.cible ? fen.cible.l : 1) * fen.g.pas - 2
                height: (fen.cible ? fen.cible.h : 1) * fen.g.pas - 2
                radius: 18
                readonly property color c: fen.cibleLibre ? Theme.accent : Theme.alerte
                color: Qt.rgba(c.r, c.g, c.b, 0.18)
                border.width: 2
                border.color: c
            }
            Repeater {
                model: modele
                delegate: Item {
                    id: tuile
                    required property string cle
                    required property int cx
                    required property int cy
                    required property int cl
                    required property int ch
                    readonly property bool enMain: fen.main !== null && fen.main.cle === cle
                    readonly property bool choisie: fen.choisi === cle
                    property var retaille: null         // [l, h] pendant qu'on tire
                    readonly property int nl: retaille ? retaille[0] : cl
                    readonly property int nh: retaille ? retaille[1] : ch
                    readonly property bool refus: retaille !== null && !B.libre(fen.places(), { id: cle, x: cx, y: cy, l: nl, h: nh }, fen.g)
                    x: enMain ? fen.mx : fen.g.x + cx * fen.g.pas + decalage
                    y: enMain ? fen.my : fen.g.y + cy * fen.g.pas + decalage
                    readonly property real decalage: B.ECART / 2 * fen.g.pas / B.REFERENCE
                    z: enMain ? 10 : (choisie ? 5 : 1)
                    width: contenu.width
                    height: contenu.height
                    rotation: enMain ? -1.5 : 0
                    opacity: enMain && fen.surBarre ? 0.5 : 1
                    Behavior on x { enabled: !tuile.enMain; NumberAnimation { duration: Theme.duree * 0.5; easing.type: Easing.OutCubic } }
                    Behavior on y { enabled: !tuile.enMain; NumberAnimation { duration: Theme.duree * 0.5; easing.type: Easing.OutCubic } }
                    Behavior on rotation { NumberAnimation { duration: 120 } }
                    VueBibelot { id: contenu; cle: tuile.cle; l: tuile.nl; h: tuile.nh; enabled: false }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -2
                        radius: 20
                        color: "transparent"
                        border.width: tuile.choisie || tuile.refus ? 2.5 : 0
                        border.color: tuile.refus || (tuile.enMain && !fen.cibleLibre && !fen.surBarre) ? Theme.alerte : Theme.accent
                    }
                    MouseArea {
                        id: prise
                        anchors.fill: parent
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        property point depart
                        onPressed: m => { depart = mapToItem(scene, m.x, m.y); fen.choisi = tuile.cle; fond.forceActiveFocus(); }
                        onPositionChanged: m => {
                            const p = mapToItem(scene, m.x, m.y);
                            if (!tuile.enMain && Math.abs(p.x - depart.x) + Math.abs(p.y - depart.y) > 6)
                                fen.prendre(tuile.cle, tuile.cl, tuile.ch, depart.x, depart.y, depart.x - tuile.x, depart.y - tuile.y, false);
                            if (tuile.enMain)
                                fen.suivre(p.x, p.y);
                        }
                        onReleased: if (tuile.enMain) fen.lacher()
                        onCanceled: fen.main = null
                    }
                    // Taille : bord droit, bord bas, coin
                    Repeater {
                        model: tuile.choisie && !tuile.enMain ? [[1, 0], [0, 1], [1, 1]] : []
                        delegate: Rectangle {
                            id: poignee
                            required property var modelData
                            readonly property bool enL: modelData[0] === 1
                            readonly property bool enH: modelData[1] === 1
                            width: enL && enH ? 20 : (enL ? 10 : 36)
                            height: enL && enH ? 20 : (enL ? 36 : 10)
                            radius: width / 2
                            x: enL ? tuile.width - width / 2 : (tuile.width - width) / 2
                            y: enH ? tuile.height - height / 2 : (tuile.height - height) / 2
                            color: Theme.accent
                            border.width: enL && enH ? 3 : 0
                            border.color: Theme.retro ? Theme.toucheHaut : Theme.texte
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -8
                                cursorShape: poignee.enL && poignee.enH ? Qt.SizeFDiagCursor : (poignee.enL ? Qt.SizeHorCursor : Qt.SizeVerCursor)
                                onPressed: tuile.retaille = [tuile.cl, tuile.ch]
                                onPositionChanged: m => {
                                    const p = mapToItem(scene, m.x, m.y);
                                    const t = B.borner(poignee.enL ? (p.x - tuile.x) / fen.g.pas : tuile.cl, poignee.enH ? (p.y - tuile.y) / fen.g.pas : tuile.ch, Bureau.definitions[tuile.cle], fen.g);
                                    if (t[0] !== tuile.nl || t[1] !== tuile.nh)
                                        tuile.retaille = t;
                                }
                                onReleased: {
                                    const t = tuile.retaille, ok = !tuile.refus;
                                    tuile.retaille = null;
                                    if (ok)
                                        fen.mettre({ id: tuile.cle, x: tuile.cx, y: tuile.cy, l: t[0], h: t[1] });
                                    else
                                        fen.message = Langue.t("Pas la place d'agrandir ici.");
                                }
                                onCanceled: tuile.retaille = null
                            }
                        }
                    }
                    // Taille en cases, et ✕
                    Rectangle {
                        visible: tuile.choisie
                        anchors { bottom: parent.top; bottomMargin: -10; left: parent.left; leftMargin: 14 }
                        width: tTaille.implicitWidth + 18
                        height: 22
                        radius: 11
                        color: Theme.accent
                        Text { id: tTaille; anchors.centerIn: parent; text: Bureau.nom(tuile.cle) + "  " + tuile.nl + " × " + tuile.nh; color: Theme.surAccent; font.family: Theme.police; font.pixelSize: 11; font.weight: Font.DemiBold }
                    }
                    Rectangle {
                        visible: tuile.choisie && !tuile.enMain
                        x: tuile.width - 15
                        y: -11
                        width: 26; height: 26; radius: 13
                        color: Theme.retro ? Theme.toucheSombre : Theme.alerte
                        Text { anchors.centerIn: parent; text: "✕"; color: Theme.retro ? Theme.surSombre : Theme.surAccent; font.pixelSize: 12 }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: fen.retirer(tuile.cle) }
                    }
                }
            }
            // Sorti de la barre, pas encore posé
            Loader {
                active: fen.main !== null && fen.main.neuf
                z: 11
                x: fen.mx
                y: fen.my
                rotation: -1.5
                sourceComponent: VueBibelot { cle: fen.main ? fen.main.cle : ""; l: fen.main ? fen.main.l : 1; h: fen.main ? fen.main.h : 1; opacity: 0.9 }
            }
        }

        // --- La barre : ceux qui attendent ---
        Rectangle {
            id: barre
            objectName: "barre"
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 28; rightMargin: 28; bottomMargin: 14 }
            height: 62
            radius: 16
            color: Theme.retro ? Theme.coque : Theme.voile(0.06)
            border.width: fen.surBarre ? 2 : 1
            border.color: fen.surBarre ? Theme.accent : Theme.bordTouche
            Text { id: tPoser; x: 18; anchors.verticalCenter: parent.verticalCenter; text: Theme.retro ? Langue.t("À poser").toUpperCase() : Langue.t("À poser"); color: Theme.paleModule; font.family: Theme.police; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: Theme.retro ? 1.6 : 0 }
            Text { id: aide; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                text: fen.main !== null && !fen.main.neuf ? Langue.t("Lâche ici pour retirer") : (fen.aPoser.length === 0 ? Langue.t("Tout est posé") : ""); color: fen.surBarre ? Theme.accentTexte : Theme.paleModule; font.family: Theme.police; font.pixelSize: 13 }
            ListView {
                id: rangee
                anchors { left: tPoser.right; leftMargin: 16; right: aide.left; rightMargin: 16; top: parent.top; bottom: parent.bottom }
                orientation: ListView.Horizontal
                spacing: 9
                clip: true
                interactive: false                  // sinon elle avale le glisser
                model: fen.aPoser
                // Molette : quand il y en a trop pour la largeur
                WheelHandler { onWheel: e => rangee.contentX = Math.max(0, Math.min(Math.max(0, rangee.contentWidth - rangee.width), rangee.contentX - e.angleDelta.y / 2)) }
                delegate: Item {
                    id: jeton
                    required property string modelData
                    readonly property var def: Bureau.definitions[modelData]
                    readonly property var taille: B.borner(def.taille[0], def.taille[1], def, fen.g)
                    width: bj.width
                    height: rangee.height
                    opacity: fen.main && fen.main.cle === modelData ? 0.35 : 1
                    Bouton { id: bj; objectName: "jeton-" + jeton.modelData; anchors.verticalCenter: parent.verticalCenter; texte: Bureau.nom(jeton.modelData) + "  " + jeton.taille[0] + "×" + jeton.taille[1] }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.OpenHandCursor
                        property point depart
                        property bool parti: false
                        onPressed: m => { depart = Qt.point(m.x, m.y); parti = false; }
                        onPositionChanged: m => {
                            const p = mapToItem(scene, m.x, m.y);
                            if (!parti && Math.abs(m.x - depart.x) + Math.abs(m.y - depart.y) > 6) {
                                parti = true;
                                fen.prendre(jeton.modelData, jeton.taille[0], jeton.taille[1], p.x, p.y, jeton.taille[0] * fen.g.pas / 2, 30, true);
                            }
                            if (parti)
                                fen.suivre(p.x, p.y);
                        }
                        onReleased: parti ? fen.lacher() : fen.poser(jeton.modelData)
                        onCanceled: fen.main = null
                    }
                }
            }
        }
    }
}
