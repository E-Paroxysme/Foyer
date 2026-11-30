import QtQuick
QtObject {
  property var command: []
  property bool running: false
  property var environment: ({})
  property string workingDirectory: ""
  property QtObject stdout
  property QtObject stderr
  property QtObject stdin
  property bool stdinEnabled: false
  signal exited(int exitCode, int exitStatus)
  signal started()
  onRunningChanged: if (running) console.log("PROCESS " + JSON.stringify(command))
  function signal(s) {}
  function write(t) {}
  function startDetached() {}
}