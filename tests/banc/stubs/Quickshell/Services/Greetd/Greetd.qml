pragma Singleton
import QtQuick
// Greetd factice : demande un mot de passe ; « bon » ouvre la session (readyToLaunch),
// tout autre est refusé. Chaque appel est écrit dans la console (SESSION, REPONSE, LAUNCH).
QtObject {
  property bool available: true
  property string attendu: "bon"
  signal authMessage(string message, bool error, bool responseRequired, bool echoResponse)
  signal authFailure(string message)
  signal readyToLaunch()
  signal launched()
  signal error(string error)
  function createSession(u) { console.log("SESSION " + u); authMessage("Password:", false, true, false); }
  function respond(r) { console.log("REPONSE " + (r === attendu ? "bonne" : "mauvaise")); if (r === attendu) readyToLaunch(); else authFailure("bad"); }
  function launch(c, env) { console.log("LAUNCH " + JSON.stringify(c)); console.log("ENV " + JSON.stringify(env || [])); }
}
