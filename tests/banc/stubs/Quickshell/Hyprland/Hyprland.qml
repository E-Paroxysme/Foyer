pragma Singleton
import QtQuick
QtObject {
  property var focusedWorkspace: ({ id: 1, name: "1" })
  property var focusedMonitor: ({ name: "eDP-1" })
  property var workspaces: ({ values: [{ id: 1, name: "1" }, { id: 2, name: "2" }] })
  property var toplevels: ({ values: [
    { workspace: { id: 1 }, wayland: { appId: "librewolf", title: "Wikipédia — LibreWolf", activated: true, activate: function(){}, close: function(){} } },
    { workspace: { id: 1 }, wayland: { appId: "foot", title: "foot — ~/foyer", activated: false, activate: function(){}, close: function(){} } },
    { workspace: { id: 2 }, wayland: { appId: "gimp", title: "schema_tp.xcf — GIMP", activated: false, activate: function(){}, close: function(){} } } ] })
  property var monitors: ({ values: [{ name: "eDP-1" }] })
  signal rawEvent(var event)
  function refreshToplevels() {}
  function refreshWorkspaces() {}
  function dispatch(d) { console.log("DISPATCH " + d); }
}