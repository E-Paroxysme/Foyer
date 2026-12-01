import QtQuick
QtObject {
  id: fv
  property string path
  property bool watchChanges
  property bool blockLoading
  property bool printErrors
  property string contenu: ""
  signal fileChanged()
  signal loaded()
  signal loadFailed(var error)
  function text() { return contenu; }
  function reload() { lire(); }
  function setText(t) { contenu = t; console.log("ECRIT " + path + " " + t.trim()); }
  function lire() {
    if (!path) return;
    const x = new XMLHttpRequest();
    try { x.open("GET", "file://" + path, false); x.send(); } catch (e) { loadFailed(e); return; }
    if (x.status === 0 || x.status === 200) { contenu = x.responseText; if (contenu) loaded(); else loadFailed(1); }
  }
  onPathChanged: Qt.callLater(lire)
}