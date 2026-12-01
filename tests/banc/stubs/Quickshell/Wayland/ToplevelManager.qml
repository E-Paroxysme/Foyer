pragma Singleton
import QtQuick
QtObject { property var toplevels: ({ values: [
  { appId: "librewolf", title: "Wikipédia — LibreWolf", activated: true, minimized: false, activate: function(){}, close: function(){} },
  { appId: "gimp", title: "schema_tp.xcf — GIMP", activated: false, minimized: false, activate: function(){}, close: function(){} } ] }) }