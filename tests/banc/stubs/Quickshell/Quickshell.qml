pragma Singleton
import QtQuick
QtObject {
  property var screens: [{ name: "eDP-1", width: 1366, height: 768 }]
  function env(n) { return n === "HOME" ? Qt.application.arguments[1] : ""; }
  function execDetached(c) { console.log("EXEC " + JSON.stringify(c)); }
  function iconPath(i, b) { return ""; }
}