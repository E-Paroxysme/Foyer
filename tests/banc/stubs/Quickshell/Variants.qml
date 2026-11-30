import QtQuick
// Variants factice : crée un objet du délégué par élément du modèle (modelData).
QtObject {
  id: v
  property var model: []
  default property Component delegate
  property var instances: []
  function refaire() {
    instances.forEach(o => o.destroy());
    const l = [];
    if (delegate)
      (model || []).forEach(m => { const o = delegate.createObject(v, { modelData: m }); if (o) l.push(o); });
    instances = l;
  }
  onModelChanged: Qt.callLater(refaire)
  onDelegateChanged: Qt.callLater(refaire)
}
