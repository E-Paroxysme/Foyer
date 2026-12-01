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
  // Réponses toutes prêtes pour quelques commandes (nom du programme + arguments)
  readonly property var reponses: ({
    "foyer-presse-papier liste": JSON.stringify({ epingles: ["Bonjour à tous, voici le TP de la semaine : lisez l'énoncé avant la séance."],
      historique: [{ id: "14", texte: "https://www.index-education.com/fr/pronote.php", image: false },
                   { id: "13", texte: "Image PNG 640x480", image: true },
                   { id: "12", texte: "sudo pacman -Syu", image: false }] })
  })
  onRunningChanged: {
    if (!running) return;
    console.log("PROCESS " + JSON.stringify(command));
    const cle = String(command[0] || "").split("/").pop() + " " + command.slice(1).join(" ");
    if (cle in reponses) {
      const r = reponses[cle];
      Qt.callLater(() => {
        if (stdout && "text" in stdout) { stdout.text = r; stdout.streamFinished(); }
        running = false;
        exited(0, 0);
      });
    }
  }
  function signal(s) {}
  function write(t) {}
  function startDetached() {}
}