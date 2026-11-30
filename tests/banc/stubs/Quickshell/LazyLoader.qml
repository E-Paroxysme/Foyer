import QtQuick
QtObject { id: l; default property Component composant; property bool active: true; property bool loading; property var item: null
  Component.onCompleted: if (composant && active) item = composant.createObject(l) }