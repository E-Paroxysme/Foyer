import QtQuick
import QtQuick.Window
Window {
  visible: true   // comme une vraie fenêtre Quickshell
  width: Number(Qt.application.arguments.length > 2 ? Qt.application.arguments[2] : 1366); height: Number(Qt.application.arguments.length > 3 ? Qt.application.arguments[3] : 768)
  property Ancres anchors: Ancres {}
  property Marges margins: Marges {}
  property int exclusiveZone: 0
  property int exclusionMode: 0
  property bool aboveWindows: true
  property bool focusable: false
  property var screen: null
  property QtObject mask: null
  property int implicitWidth: width
  property int implicitHeight: height
}