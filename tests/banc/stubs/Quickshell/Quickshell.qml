pragma Singleton
import QtQuick
QtObject {
  property var screens: [{ name: "eDP-1", width: Number(Qt.application.arguments[2] || 1366), height: Number(Qt.application.arguments[3] || 768) }]
  function env(n) { return n === "HOME" ? Qt.application.arguments[1] : n === "USER" ? "elie" : ""; }
  function execDetached(c) { console.log("EXEC " + JSON.stringify(c)); }
  function processId() { return 1; }
  function iconPath(i, b) { return ""; }
}