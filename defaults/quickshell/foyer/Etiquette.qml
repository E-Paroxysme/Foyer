// Géré par Foyer. Élément des réglages (Etiquette).
// --- Petits éléments réutilisés ----------------------------------------------------
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Text {
    property string texte
    text: texte.toUpperCase()
    color: Theme.discret
    font.family: Theme.police
    font.pixelSize: 11
    font.weight: Font.DemiBold
    font.letterSpacing: 1.8
}
