import QtQuick
// Banc d'essai : raccourci global (Hyprland) sans effet. Le vrai type a aussi
// une propriété « pressed », impossible à imiter à côté du signal en QML.
QtObject {
    property string appid: "quickshell"
    property string name
    property string description
    signal pressed
    signal released
}
