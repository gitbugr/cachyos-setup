// Sound (as Omarchy 4.5's audio panel): output volume + mute, the output
// device list, the microphone, and each app's volume.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

BarPopup {
  id: p
  title: "Sound"

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var source: Pipewire.defaultAudioSource
  readonly property var nodes: Pipewire.nodes.values
  readonly property var sinks: nodes.filter(n => n.isSink && !n.isStream && n.audio)
  readonly property var apps: nodes.filter(n => n.isStream && !n.isSink && n.audio)

  PwObjectTracker { objects: [p.sink, p.source].concat(p.sinks, p.apps).filter(n => n) }

  function nameOf(n) {
    if (!n) return ""
    return n.properties["application.name"] || n.nickname || n.description || n.name
  }

  headerRight: PButton {
    text: p.sink && p.sink.audio && p.sink.audio.muted ? "Unmute" : "Mute"
    active: p.sink && p.sink.audio && p.sink.audio.muted
    onClicked: if (p.sink && p.sink.audio) p.sink.audio.muted = !p.sink.audio.muted
  }

  PLabel { text: "Output  " + Math.round((p.sink && p.sink.audio ? p.sink.audio.volume : 0) * 100) + "%" }
  PSlider {
    width: parent.width
    value: p.sink && p.sink.audio ? p.sink.audio.volume : 0
    onMoved: v => { if (p.sink && p.sink.audio) { p.sink.audio.muted = false; p.sink.audio.volume = v } }
  }
  Column {
    width: parent.width
    visible: p.sinks.length > 1
    Repeater {
      model: p.sinks
      PRow {
        required property var modelData
        icon: ""
        text: p.nameOf(modelData)
        current: p.sink === modelData
        status: current ? "" : ""
        onClicked: Pipewire.preferredDefaultAudioSink = modelData
      }
    }
  }

  PLabel {
    text: "Input  " + (p.source && p.source.audio ? (p.source.audio.muted ? "muted" : Math.round(p.source.audio.volume * 100) + "%") : "none")
  }
  PSlider {
    width: parent.width
    visible: p.source !== null
    value: p.source && p.source.audio ? p.source.audio.volume : 0
    onMoved: v => { if (p.source && p.source.audio) { p.source.audio.muted = false; p.source.audio.volume = v } }
  }

  PLabel { text: "Apps"; visible: p.apps.length > 0 }
  Repeater {
    model: p.apps
    Column {
      required property var modelData
      width: parent.width
      spacing: 4
      PLabel { width: parent.width; text: p.nameOf(modelData) + "  " + Math.round((modelData.audio ? modelData.audio.volume : 0) * 100) + "%"; opacity: 0.8 }
      PSlider {
        width: parent.width
        value: modelData.audio ? modelData.audio.volume : 0
        onMoved: v => { if (modelData.audio) modelData.audio.volume = v }
      }
    }
  }
}
