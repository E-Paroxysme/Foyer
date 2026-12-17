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
    "foyer-ambiance liste": JSON.stringify([
      { id: "braise", nom: "Braise", description: "Le bureau Foyer d'origine", apercu: "", accent: "#e8875a", panneau: "#1c1714", code: false, autorisee: true, active: false },
      { id: "atelier", nom: "Atelier", description: "Rétro clair", apercu: "", accent: "#ff5a1f", panneau: "#eeece7", code: false, autorisee: true, active: false },
      { id: "barre-du-haut", nom: "Barre du haut", description: "Une barre en haut de l'écran", apercu: "", accent: "#4f8fe0", panneau: "#121821", code: true, autorisee: true, active: true },
      { id: "partagee", nom: "Néon partagée", description: "Installée", apercu: "", accent: "#e04fd0", panneau: "#16101c", code: true, autorisee: false, active: false }]),
    "foyer-presse-papier liste": JSON.stringify({ epingles: ["Bonjour à tous, voici le TP de la semaine : lisez l'énoncé avant la séance."],
      historique: [{ id: "14", texte: "https://fr.wikipedia.org/wiki/Foyer", image: false },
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
        else if (stdout && "splitMarker" in stdout) String(r).split("\n").forEach(l => stdout.read(l));
        running = false;
        exited(0, 0);
      });
    }
  }
  function signal(s) {}
  function write(t) {}
  function startDetached() {}
}