import QtQuick
QtObject { id: l; default property Component composant; property bool active: true; property bool loading; property var item: null
  property string source: ""
  Component.onCompleted: {
    if (!active) return;
    if (composant) { item = composant.createObject(l); return; }
    if (source) {
      const c = Qt.createComponent(source);
      if (c.status === Component.Ready) item = c.createObject(l);
      else console.warn("Foyer : erreur dans " + source + " :\n" + c.errorString());
    }
  }
}
