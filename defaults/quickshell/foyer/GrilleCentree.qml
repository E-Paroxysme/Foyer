// Géré par Foyer. Grille de touches dont chaque rangée est centrée dans sa carte,
// la dernière aussi quand elle est incomplète (une GridLayout la laisse à gauche).
// Les cases ont toutes la même largeur ; chaque délégué se place avec
//   x: grille.xDe(index); y: grille.yDe(index); width: grille.case_
// Les délégués restent enfants directs (Hub.tuileSous les retrouve par x/y).
import QtQuick
import QtQuick.Layouts

Item {
    id: grille
    property int colonnes: 4
    property int nombre: 0
    property real espaceH: 10
    property real espaceV: 10
    // Largeur d'une case : 0 = la grille entière divisée en « colonnes »
    property real largeurCase: 0
    readonly property real case_: largeurCase > 0 ? largeurCase : Math.max(1, (width - espaceH * (colonnes - 1)) / colonnes)
    // Hauteur d'une rangée : la plus haute case (étiquettes sur deux lignes…)
    readonly property real hauteurRangee: {
        let h = 0;
        for (let i = 0; i < children.length; i++)
            if (children[i].visible && children[i].implicitHeight > h) h = children[i].implicitHeight;
        return h;
    }
    readonly property int rangees: Math.ceil(nombre / Math.max(1, colonnes))
    implicitHeight: rangees > 0 ? rangees * hauteurRangee + (rangees - 1) * espaceV : 0

    function xDe(i) {
        const c = Math.max(1, colonnes);
        const r = Math.floor(i / c);
        const dansRangee = Math.min(c, nombre - r * c);
        const largeurRangee = dansRangee * case_ + (dansRangee - 1) * espaceH;
        return (width - largeurRangee) / 2 + (i % c) * (case_ + espaceH);
    }
    function yDe(i) {
        return Math.floor(i / Math.max(1, colonnes)) * (hauteurRangee + espaceV);
    }
}
