pragma Singleton
import QtQuick
QtObject {
  property QtObject lecteur: QtObject {
    property string identity: "Spotify"; property string desktopEntry: "spotify"
    property string trackTitle: "Feeling Good"; property string trackArtist: "Nina Simone"; property var trackArtists: ["Nina Simone"]; property string trackAlbum: "I Put a Spell on You"
    property string trackArtUrl: ""; property bool isPlaying: true; property int playbackState: 1
    property real position: 83; property real length: 177; property bool positionSupported: true; property bool lengthSupported: true
    property bool canGoNext: true; property bool canGoPrevious: true; property bool canTogglePlaying: true; property bool canPlay: true; property bool canPause: true; property bool canSeek: true; property bool canControl: true
    property real volume: 1
    function togglePlaying() { isPlaying = !isPlaying } function next() {} function previous() {} function play() { isPlaying = true } function pause() { isPlaying = false } function stop() {}
  }
  property var players: ({ values: [lecteur] })
}