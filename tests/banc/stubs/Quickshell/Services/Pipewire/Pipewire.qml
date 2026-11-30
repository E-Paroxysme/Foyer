pragma Singleton
import QtQuick
QtObject {
  id: pw
  property QtObject defaultAudioSink: QtObject { property string name: "alsa_output"; property string description: "Haut-parleurs"; property string nickname: ""; property bool isSink: true; property bool isStream: false; property bool ready: true; property var properties: ({})
    property QtObject audio: QtObject { property real volume: 0.64; property bool muted: false; property var volumes: [0.64, 0.64] } }
  property QtObject defaultAudioSource: QtObject { property string name: "alsa_input"; property string description: "Micro interne"; property bool isSink: false; property bool isStream: false; property bool ready: true; property var properties: ({})
    property QtObject audio: QtObject { property real volume: 0.5; property bool muted: false } }
  property var preferredDefaultAudioSink: null
  property var preferredDefaultAudioSource: null
  property var flux: [
    { id: 41, name: "librewolf", description: "LibreWolf", isStream: true, isSink: true, ready: true, audio: { volume: 0.8, muted: false }, properties: { "media.class": "Stream/Output/Audio", "application.name": "LibreWolf", "application.icon-name": "librewolf", "media.name": "YouTube" } },
    { id: 42, name: "spotify", description: "Spotify", isStream: true, isSink: true, ready: true, audio: { volume: 0.7, muted: false }, properties: { "media.class": "Stream/Output/Audio", "application.name": "Spotify", "application.icon-name": "spotify", "media.name": "Feeling Good" } }
  ]
  property var nodes: ({ values: [defaultAudioSink, defaultAudioSource].concat(flux) })
}