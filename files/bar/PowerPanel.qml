// Battery (as Omarchy 4.5's power panel): charge, state and time, the power
// profile, and CPU / memory use.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

BarPopup {
  id: p
  title: "Battery"
  readonly property var dev: UPower.displayDevice
  readonly property real pct: dev ? (dev.percentage > 1 ? dev.percentage : dev.percentage * 100) : 0
  readonly property bool charging: dev && dev.state === UPowerDeviceState.Charging
  readonly property bool full: dev && dev.state === UPowerDeviceState.FullyCharged
  property string profile: ""
  property var profiles: []
  property real cpu: 0
  property real mem: 0
  property var lastCpu: null

  function hm(s) {
    if (!s || s <= 0) return ""
    const h = Math.floor(s / 3600), m = Math.round((s % 3600) / 60)
    return (h > 0 ? h + "h " : "") + m + "m"
  }

  onOpened: { profReader.running = true; stats.running = true }

  Process {
    id: profReader
    command: ["sh", "-c", "powerprofilesctl get; powerprofilesctl list | sed -nE 's/^[ *]+([a-z-]+):$/\\1/p'"]
    stdout: StdioCollector {
      onStreamFinished: { const l = this.text.trim().split("\n"); p.profile = l[0]; p.profiles = l.slice(1) }
    }
  }
  Process {
    id: stats
    command: ["sh", "-c", "head -1 /proc/stat; awk '/MemTotal|MemAvailable/ {print $2}' /proc/meminfo"]
    stdout: StdioCollector {
      onStreamFinished: {
        const l = this.text.trim().split("\n")
        const f = l[0].split(/\s+/).slice(1).map(Number)
        const idle = f[3] + f[4], total = f.reduce((a, b) => a + b, 0)
        if (p.lastCpu) p.cpu = 1 - (idle - p.lastCpu.idle) / Math.max(1, total - p.lastCpu.total)
        p.lastCpu = { idle: idle, total: total }
        p.mem = 1 - Number(l[2]) / Number(l[1])
      }
    }
  }
  Timer { interval: 2000; running: p.visible; repeat: true; onTriggered: stats.running = true }

  PLabel {
    text: Math.round(p.pct) + "%"
    font.pixelSize: 24
    font.bold: true
    color: !p.charging && p.pct <= 20 ? Theme.warn : Theme.fg
  }
  PLabel {
    opacity: 0.75
    text: p.full ? "Fully charged"
      : p.charging ? "Charging" + (p.dev.timeToFull > 0 ? " · " + p.hm(p.dev.timeToFull) + " to full" : "")
      : "On battery" + (p.dev && p.dev.timeToEmpty > 0 ? " · " + p.hm(p.dev.timeToEmpty) + " left" : "")
  }
  PLabel {
    visible: p.dev && p.dev.changeRate > 0
    opacity: 0.6
    font.pixelSize: 11
    text: p.dev ? p.dev.changeRate.toFixed(1) + " W" : ""
  }

  PLabel { text: "Power profile"; visible: p.profiles.length > 0 }
  Row {
    spacing: 4
    visible: p.profiles.length > 0
    Repeater {
      model: p.profiles
      PButton {
        required property string modelData
        text: modelData
        active: p.profile === modelData
        onClicked: { Quickshell.execDetached(["powerprofilesctl", "set", modelData]); p.profile = modelData }
      }
    }
  }

  PLabel { text: "CPU  " + Math.round(p.cpu * 100) + "%" }
  PSlider { width: parent.width; value: p.cpu; enabled: false }
  PLabel { text: "Memory  " + Math.round(p.mem * 100) + "%" }
  PSlider { width: parent.width; value: p.mem; enabled: false }
}
