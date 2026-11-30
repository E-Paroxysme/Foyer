pragma Singleton
import QtQuick
QtObject {
  property var applications: ({ values: [
    { id: "librewolf", name: "LibreWolf", icon: "librewolf", genericName: "Navigateur", keywords: [], categories: [], execute: function(){} },
    { id: "org.gnome.Nautilus", name: "Fichiers", icon: "folder", genericName: "", keywords: [], categories: [], execute: function(){} },
    { id: "spotify", name: "Spotify", icon: "spotify", genericName: "Musique", keywords: [], categories: [], execute: function(){} },
    { id: "gimp", name: "GIMP", icon: "gimp", genericName: "Image", keywords: [], categories: [], execute: function(){} } ] })
  function byId(i) { for (const a of applications.values) if (a.id === i) return a; return null; }
  function heuristicLookup(i) { return byId(i); }
}